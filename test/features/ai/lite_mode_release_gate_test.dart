// Guards the "lite mode" release default for the AI chat.
//
// The 0.5B on-device model does its own arithmetic and nothing checks the
// figures it writes, so production builds answer with facts computed in Dart
// and never load, offer or download the model. FeatureFlags.generativeAi
// (`--dart-define=GENERATIVE_AI=true`) turns the model back on for testing.
//
// What this file does NOT cover: running initDependencyInjection() (it needs
// opened Hive boxes and Firebase). The DI group below is a TEXT check on
// lib/core/di/injection_container.dart, not an execution of the wiring.

import 'dart:io';

import 'package:expense_flow_app/core/config/feature_flags.dart';
import 'package:expense_flow_app/features/ai/domain/entities/embedding_chunk.dart';
import 'package:expense_flow_app/features/ai/domain/entities/retrieved_chunk.dart';
import 'package:expense_flow_app/features/ai/domain/services/answer/answer_strategy.dart';
import 'package:flutter_test/flutter_test.dart';

RetrievedChunk _fact(String text) {
  final t = DateTime(2026, 12, 1);
  return RetrievedChunk(
    chunk: EmbeddingChunk(
      id: text,
      chunkType: 'transaction',
      text: text,
      sourceId: text,
      createdAt: t,
      updatedAt: t,
    ),
    similarity: .9,
  );
}

/// The text of the `sl.registerLazySingleton...(` call whose body starts
/// with [marker], up to the next registration.
String _registration(String source, String marker) {
  final start = source.indexOf(marker);
  expect(start, isNonNegative, reason: '"$marker" not found');
  final next = source.indexOf('sl.register', start + marker.length);
  return source.substring(start, next == -1 ? source.length : next);
}

void main() {
  test('FeatureFlags.generativeAi is off without --dart-define', () {
    // `flutter test` here runs without --dart-define=GENERATIVE_AI=true, as
    // `flutter build appbundle --release` does by default.
    expect(FeatureFlags.generativeAi, isFalse);
  });

  group('TemplateAnswerStrategy.factsOnlyNote', () {
    const strategy = TemplateAnswerStrategy(
      note: TemplateAnswerStrategy.factsOnlyNote,
    );

    test('blames neither the phone nor a missing download', () {
      final note = TemplateAnswerStrategy.factsOnlyNote.toLowerCase();
      for (final word in ['memory', 'limited', 'download', 'lite mode']) {
        expect(note, isNot(contains(word)), reason: word);
      }
    });

    test('shows chunk facts verbatim, then the neutral note', () async {
      const facts = [
        '₹12,400 spent on Rent (Bills) on Dec 1, 2026.',
        'Food: ₹3250.50 spent across 14 transactions from Nov 1, 2026 to '
            'Nov 30, 2026.',
      ];
      final text = await strategy
          .answer(question: 'q', chunks: [for (final f in facts) _fact(f)])
          .join();

      for (final f in facts) {
        expect(text, contains('• $f\n'));
      }
      expect(text, endsWith(TemplateAnswerStrategy.factsOnlyNote));
      final lower = text.toLowerCase();
      for (final word in ['memory', 'limited', 'download']) {
        expect(lower, isNot(contains(word)), reason: word);
      }
    });

    test('says nothing was found for no chunks, without the note', () async {
      final text = await strategy
          .answer(question: 'q', chunks: const [])
          .join();
      expect(text, TemplateAnswerStrategy.nothingFound);
    });
  });

  // TEXT checks only: they read the DI source and assert the flag gates each
  // model-backed dependency. They guard against the ternaries being removed
  // or inverted; they do not prove the container resolves.
  group('injection_container.dart wiring (text check)', () {
    final source = File(
      'lib/core/di/injection_container.dart',
    ).readAsStringSync();
    final compact = source.replaceAll(RegExp(r'\s+'), '');

    test('AnswerStrategy is facts-only when the flag is off', () {
      final reg = _registration(
        compact,
        'sl.registerLazySingleton<AnswerStrategy>(',
      );
      expect(
        reg,
        contains('()=>FeatureFlags.generativeAi?AdaptiveAnswerStrategy('),
      );
      expect(
        reg,
        contains(
          ':constTemplateAnswerStrategy(note:TemplateAnswerStrategy.factsOnlyNote,)',
        ),
      );
    });

    test('the weekly digest has no model writer when the flag is off', () {
      final reg = _registration(compact, '()=>GenerateWeeklyDigestUseCase(');
      expect(
        reg,
        contains('writer:FeatureFlags.generativeAi?GemmaDigestWriter('),
      );
      expect(RegExp(r'GemmaDigestWriter\([^?]*\):null,').hasMatch(reg), isTrue);
    });

    test('voice parsing has no model refiner when the flag is off', () {
      final reg = _registration(compact, '()=>ParseVoiceExpenseUseCase(');
      expect(
        reg,
        contains('refiner:FeatureFlags.generativeAi?GemmaVoiceExpenseRefiner('),
      );
      expect(
        RegExp(r'GemmaVoiceExpenseRefiner\([^?]*\):null,').hasMatch(reg),
        isTrue,
      );
    });
  });
}
