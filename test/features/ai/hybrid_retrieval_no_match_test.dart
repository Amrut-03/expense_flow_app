// Guards hybrid retrieval when nothing matches the question.
//
// It used to fall back to `lexical.retrieve`, which returns the most recently
// updated chunks with similarity 1.0, so a question about a month with no
// data was answered with another month's figures shown as perfect matches.
// Now an empty result reaches the answer strategy, which says nothing was
// found.

import 'package:expense_flow_app/features/ai/domain/entities/embedding_chunk.dart';
import 'package:expense_flow_app/features/ai/domain/entities/retrieved_chunk.dart';
import 'package:expense_flow_app/features/ai/domain/repositories/embedding_chunk_repository.dart';
import 'package:expense_flow_app/features/ai/domain/services/answer/answer_strategy.dart';
import 'package:expense_flow_app/features/ai/domain/services/retrieval/hybrid_retrieval_service.dart';
import 'package:expense_flow_app/features/ai/domain/services/retrieval/lexical_retrieval_service.dart';
import 'package:expense_flow_app/features/ai/domain/services/retrieval/retrieval_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryChunks implements EmbeddingChunkRepository {
  _MemoryChunks(List<EmbeddingChunk> chunks)
    : byId = {for (final c in chunks) c.id: c};

  final Map<String, EmbeddingChunk> byId;

  @override
  Future<List<EmbeddingChunk>> getAllChunks() async => byId.values.toList();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Real lexical scoring; counts calls to [retrieve], the variant that falls
/// back to the most recent chunks.
class _SpyLexical extends LexicalRetrievalService {
  _SpyLexical(List<EmbeddingChunk> chunks)
    : super(chunkRepository: _MemoryChunks(chunks));

  int recentFallbackCalls = 0;

  @override
  Future<List<RetrievedChunk>> retrieve({
    required String query,
    int topK = RetrievalService.defaultTopK,
    double minScore = 0.0,
  }) {
    recentFallbackCalls++;
    return super.retrieve(query: query, topK: topK, minScore: minScore);
  }
}

class _FixedVector implements RetrievalService {
  _FixedVector(this.results);
  final List<RetrievedChunk> results;

  @override
  Future<List<RetrievedChunk>> retrieve({
    required String query,
    int topK = RetrievalService.defaultTopK,
    double minScore = 0.0,
  }) async => results.take(topK).toList();
}

/// The embedding model is missing or the chunks are not embedded yet.
class _FailingVector implements RetrievalService {
  @override
  Future<List<RetrievedChunk>> retrieve({
    required String query,
    int topK = RetrievalService.defaultTopK,
    double minScore = 0.0,
  }) async => throw StateError('embedding model not loaded');
}

EmbeddingChunk _chunk(String id, String text, DateTime updated) =>
    EmbeddingChunk(
      id: id,
      chunkType: 'transaction',
      text: text,
      sourceId: id,
      createdAt: updated,
      updatedAt: updated,
    );

final _store = [
  _chunk(
    'a',
    '₹500 spent on Dominos (Food) on Jul 24, 2026.',
    DateTime(2026, 7, 24),
  ),
  _chunk(
    'b',
    '₹249 spent on Zepto (Groceries) on Dec 20, 2026.',
    DateTime(2026, 12, 20),
  ),
  _chunk(
    'c',
    '₹9000 spent on Rent (Bills) on Dec 1, 2026.',
    DateTime(2026, 12, 1),
  ),
];

RetrievedChunk _hit(EmbeddingChunk c, double s) =>
    RetrievedChunk(chunk: c, similarity: s);

void main() {
  group('nothing matched', () {
    test('returns [] and never uses the recent-chunks fallback', () async {
      final lexical = _SpyLexical(_store);
      final service = HybridRetrievalService(
        vector: _FixedVector(const []),
        lexical: lexical,
      );

      final results = await service.retrieve(query: 'insurance premium');

      expect(results, isEmpty);
      expect(lexical.recentFallbackCalls, 0);
    });

    test('returns [] when the vector side fails and no word matches', () async {
      final lexical = _SpyLexical(_store);
      final service = HybridRetrievalService(
        vector: _FailingVector(),
        lexical: lexical,
      );

      expect(await service.retrieve(query: 'insurance premium'), isEmpty);
      expect(lexical.recentFallbackCalls, 0);
    });

    test('returns [] for a stop-words-only question', () async {
      final lexical = _SpyLexical(_store);
      final service = HybridRetrievalService(
        vector: _FixedVector(const []),
        lexical: lexical,
      );

      expect(await service.retrieve(query: 'how much did I spend'), isEmpty);
      expect(lexical.recentFallbackCalls, 0);
    });

    test('the facts-only answer then says nothing was found', () async {
      final service = HybridRetrievalService(
        vector: _FixedVector(const []),
        lexical: _SpyLexical(_store),
      );
      final chunks = await service.retrieve(query: 'insurance premium');

      final answer = await const TemplateAnswerStrategy(
        note: TemplateAnswerStrategy.factsOnlyNote,
      ).answer(question: 'insurance premium', chunks: chunks).join();

      expect(answer, TemplateAnswerStrategy.nothingFound);
      expect(answer, isNot(contains('₹')));
    });
  });

  group('with matches, fusion is unchanged', () {
    test('a chunk ranked by both sides comes first', () async {
      final lexical = _SpyLexical(_store);
      final service = HybridRetrievalService(
        vector: _FixedVector([_hit(_store[0], .8), _hit(_store[1], .7)]),
        lexical: lexical,
      );

      final results = await service.retrieve(query: 'Zepto');

      expect(results.map((r) => r.chunk.id), ['b', 'a']);
      // b: vector rank 2 + lexical rank 1; a: vector rank 1 only (k = 60).
      expect(
        results[0].similarity,
        closeTo((1 / 62 + 1 / 61) / (2 / 61), 1e-9),
      );
      expect(results[1].similarity, closeTo((1 / 61) / (2 / 61), 1e-9));
      expect(lexical.recentFallbackCalls, 0);
    });

    test('lexical alone still answers when the vector side fails', () async {
      final service = HybridRetrievalService(
        vector: _FailingVector(),
        lexical: _SpyLexical(_store),
      );

      final results = await service.retrieve(query: 'Rent');

      expect(results.map((r) => r.chunk.id), ['c']);
      expect(results.single.similarity, closeTo(0.5, 1e-9));
    });
  });

  group('a year in the question', () {
    // Chunk dates now carry the year, so "July 2025" can be told apart from
    // July 2026. Lexical matching also accepts a chunk word that is a prefix
    // of the query term (`token.startsWith(word)`), so the query term "2025"
    // matches the day "20" in "Jul 20, 2026" or the day "2" in "Aug 2, 2026",
    // and the other year's chunk scores as a full match.
    final jul2025 = _chunk(
      'y25',
      '₹700 spent on Swiggy (Food) on Jul 3, 2025.',
      DateTime(2025, 7, 3),
    );
    final jul2026 = _chunk(
      'y26',
      '₹1200 spent on Swiggy (Food) on Jul 20, 2026.',
      DateTime(2026, 7, 20),
    );

    test('a July 2025 question ranks the 2025 chunk above 2026', () async {
      final service = HybridRetrievalService(
        vector: _FixedVector(const []),
        lexical: _SpyLexical([jul2025, jul2026]),
      );

      final results = await service.retrieve(query: 'Swiggy July 2025');

      expect(results, isNotEmpty);
      expect(
        results.first.chunk.id,
        'y25',
        reason: 'got ${results.map((r) => r.chunk.text).toList()}',
      );
    });
  });
}
