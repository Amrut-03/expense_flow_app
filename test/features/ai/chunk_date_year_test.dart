// Guards the year in AI chunk dates.
//
// Chunk dates used to read "Jul 1" with no year, so a question about July
// 2025 could be answered with July 2026 figures (lexical and vector search
// could not tell the two months apart, and neither could the reader). Every
// chunk generator that prints a day now goes through
// ChunkTextFormatter.date, which includes the year.

import 'package:expense_flow_app/features/ai/domain/entities/chunk_inputs.dart';
import 'package:expense_flow_app/features/ai/domain/entities/embedding_chunk.dart';
import 'package:expense_flow_app/features/ai/domain/repositories/embedding_chunk_repository.dart';
import 'package:expense_flow_app/features/ai/domain/services/chunk_generators/category_summary_chunk_generator.dart';
import 'package:expense_flow_app/features/ai/domain/services/chunk_generators/chunk_text_formatter.dart';
import 'package:expense_flow_app/features/ai/domain/services/chunk_generators/transaction_chunk_generator.dart';
import 'package:expense_flow_app/features/expense/domain/usecases/summary_refresh/refresh_summaries_usecase.dart';
import 'package:expense_flow_app/features/expense/domain/usecases/summary_refresh/transaction_summary_refresher.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/expense_factory.dart';
import '../../helpers/in_memory_expense_repository.dart';

class _MemoryChunks implements EmbeddingChunkRepository {
  final Map<String, EmbeddingChunk> byId = {};

  @override
  Future<void> deleteChunk(String id) async => byId.remove(id);
  @override
  Future<List<EmbeddingChunk>> getAllChunks() async => byId.values.toList();
  @override
  Future<void> saveChunk(EmbeddingChunk chunk) async => byId[chunk.id] = chunk;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransactionChunkInput _txn(DateTime date) => TransactionChunkInput(
  id: 't1',
  merchant: 'Dominos',
  categoryName: 'Food',
  amount: 500,
  date: date,
);

CategorySummaryChunkInput _july(int year) => CategorySummaryChunkInput(
  id: 'category-food-$year-07',
  categoryName: 'Food',
  totalSpent: 8200,
  transactionCount: 12,
  periodStart: DateTime(year, 7, 1),
  periodEnd: DateTime(year, 7, 31),
);

void main() {
  group('ChunkTextFormatter.date', () {
    test('includes the year', () {
      expect(ChunkTextFormatter.date(DateTime(2026, 8, 2)), 'Aug 2, 2026');
      expect(ChunkTextFormatter.date(DateTime(2028, 2, 29)), 'Feb 29, 2028');
      expect(ChunkTextFormatter.date(DateTime(2026, 12, 31)), 'Dec 31, 2026');
    });
  });

  group('TransactionChunkGenerator', () {
    test('states the full date with the year', () {
      final text = TransactionChunkGenerator().generate(
        _txn(DateTime(2025, 7, 1)),
      );
      expect(text, '₹500 spent on Dominos (Food) on Jul 1, 2025.');
    });

    test('the same day in different years gives different text', () {
      final g = TransactionChunkGenerator();
      expect(
        g.generate(_txn(DateTime(2025, 7, 1))),
        isNot(g.generate(_txn(DateTime(2026, 7, 1)))),
      );
    });
  });

  group('CategorySummaryChunkGenerator', () {
    test('states both period ends with the year', () {
      final text = CategorySummaryChunkGenerator().generate(_july(2025));
      expect(
        text,
        'Food: ₹8200 spent across 12 transactions '
        'from Jul 1, 2025 to Jul 31, 2025.',
      );
    });

    test('July 2025 and July 2026 summaries differ', () {
      final g = CategorySummaryChunkGenerator();
      final a = g.generate(_july(2025));
      final b = g.generate(_july(2026));
      expect(a, isNot(b));
      expect(a, contains('2025'));
      expect(a, isNot(contains('2026')));
      expect(b, contains('2026'));
      expect(b, isNot(contains('2025')));
    });
  });

  test(
    'a stored year-less chunk is rewritten with the year on refresh',
    () async {
      // Phones upgrading from the old format hold chunks like "on Jul 1.".
      // The launch-time refresh compares text and must replace them, and mark
      // them for re-embedding, without any change to the expense itself.
      final expenses = InMemoryExpenseRepository();
      final expense = expenseOf(amount: 500, date: DateTime(2025, 7, 1));
      await expenses.addExpense(expense);

      final old = DateTime(2025, 7, 1);
      final chunks = _MemoryChunks()
        ..byId['transaction-${expense.id}'] = EmbeddingChunk(
          id: 'transaction-${expense.id}',
          chunkType: 'transaction',
          text: '₹500 spent on Food (Food) on Jul 1.',
          sourceId: expense.id,
          createdAt: old,
          updatedAt: old,
        );

      await RefreshSummariesUseCase(
        chunkRepository: chunks,
        refreshers: [
          TransactionSummaryRefresher(
            expenseRepository: expenses,
            generator: TransactionChunkGenerator(),
          ),
        ],
      )();

      final updated = chunks.byId['transaction-${expense.id}']!;
      expect(updated.text, contains('Jul 1, 2025'));
      expect(updated.needsEmbedding, isTrue);
      expect(updated.createdAt, old);
    },
  );
}
