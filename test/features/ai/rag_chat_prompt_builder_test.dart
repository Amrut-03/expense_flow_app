import 'package:expense_flow_app/features/ai/domain/entities/chat_turn.dart';
import 'package:expense_flow_app/features/ai/domain/entities/embedding_chunk.dart';
import 'package:expense_flow_app/features/ai/domain/entities/retrieved_chunk.dart';
import 'package:expense_flow_app/features/ai/domain/services/chat/rag_chat_prompt_builder.dart';
import 'package:flutter_test/flutter_test.dart';

RetrievedChunk chunk(String id, String text) {
  final now = DateTime(2026, 12, 1);
  return RetrievedChunk(
    chunk: EmbeddingChunk(
      id: id,
      chunkType: 'transaction',
      text: text,
      sourceId: id,
      createdAt: now,
      updatedAt: now,
    ),
    similarity: 1,
  );
}

String contextOf(String prompt) =>
    prompt.split('Context:\n')[1].split('\n\n').first;

void main() {
  test('default budget keeps the prompt small for a 1280-token window', () {
    const builder = RagChatPromptBuilder();
    final prompt = builder.build(
      question: 'How much did I spend on food?',
      chunks: [for (var i = 0; i < 20; i++) chunk('$i', 'x' * 300)],
      history: [
        for (var i = 0; i < 10; i++)
          ChatTurn(text: 'turn $i ${'y' * 1000}', isUser: i.isEven),
      ],
    );

    // ~3.5 chars/token: instruction + prompt stay well under ~1000 tokens.
    expect(builder.systemInstruction.length + prompt.length, lessThan(3200));
    expect(prompt, isNot(contains('turn 7')));
    expect(prompt, contains('turn 8'));
    expect(prompt, contains('turn 9'));
  });

  test('skips entries that do not fit instead of cutting them', () {
    const builder = RagChatPromptBuilder(maxContextLength: 60);
    final prompt = builder.build(
      question: 'q',
      chunks: [
        chunk('a', 'Food ₹100 on Dec 1.'),
        chunk('b', 'A very long entry that would not fit in what is left.'),
        chunk('c', 'Rent ₹9000.'),
      ],
    );

    final context = contextOf(prompt);
    expect(context, contains('Food ₹100 on Dec 1.'));
    expect(context, contains('Rent ₹9000.'));
    expect(context, isNot(contains('A very long')));
    expect(context.length, lessThanOrEqualTo(60));
  });

  test('shortens the best entry at a word when even it does not fit', () {
    // Previously a hard cut to exactly maxContextLength characters, which
    // could leave half an amount or date in the prompt. Now the cut lands on
    // a word boundary and is marked with an ellipsis.
    const builder = RagChatPromptBuilder(maxContextLength: 20);
    final prompt = builder.build(
      question: 'q',
      chunks: [chunk('a', 'z' * 100)],
    );
    final context = contextOf(prompt);
    expect(context.length, lessThanOrEqualTo(20));
    expect(context, endsWith('…'));
    // '[transaction] zzz…' has one break, after the label; the 100-letter
    // word is not cut, so it is dropped whole.
    expect(context, '[transaction]…');
    expect(context, isNot(contains('z')));
  });

  test('clips long history turns', () {
    const builder = RagChatPromptBuilder(maxHistoryTurnLength: 10);
    final prompt = builder.build(
      question: 'q',
      chunks: const [],
      history: const [ChatTurn(text: '0123456789ABCDEF', isUser: false)],
    );
    expect(prompt, contains('Assistant: 0123456789…'));
    expect(prompt, isNot(contains('ABCDEF')));
  });

  group('Today line', () {
    test('starts the prompt with the injected date', () {
      final builder = RagChatPromptBuilder(now: () => DateTime(2026, 12, 28));
      final prompt = builder.build(question: 'q', chunks: const []);
      expect(prompt, startsWith('Today: 28 Dec 2026\n\nContext:\n'));
    });

    test('formats leap day and the first day of a year', () {
      String today(DateTime d) => RagChatPromptBuilder(
        now: () => d,
      ).build(question: 'q', chunks: const []).split('\n').first;

      expect(today(DateTime(2028, 2, 29)), 'Today: 29 Feb 2028');
      expect(today(DateTime(2027, 1, 1)), 'Today: 1 Jan 2027');
      expect(today(DateTime(2026, 12, 31, 23, 59)), 'Today: 31 Dec 2026');
    });

    test('default budget still holds with the Today line', () {
      final builder = RagChatPromptBuilder(now: () => DateTime(2026, 12, 28));
      final prompt = builder.build(
        question: 'How much did I spend on food?',
        chunks: [for (var i = 0; i < 20; i++) chunk('$i', 'x' * 300)],
        history: [
          for (var i = 0; i < 10; i++)
            ChatTurn(text: 'turn $i ${'y' * 1000}', isUser: i.isEven),
        ],
      );

      expect(prompt, contains('Today: 28 Dec 2026'));
      expect(builder.systemInstruction.length + prompt.length, lessThan(3200));
      expect(
        contextOf(prompt).length,
        lessThanOrEqualTo(RagChatPromptBuilder.defaultMaxContextLength),
      );
    });
  });

  group('clipAtWord', () {
    const amountText = 'Rent ₹12,400 paid and ₹3,250.50 on Food';
    const dateText = 'Paid ₹12,400 to Dominos on Aug 2, 2026 for dinner';

    test('returns the text unchanged when it fits', () {
      expect(RagChatPromptBuilder.clipAtWord('Food ₹500', 20), 'Food ₹500');
      expect(RagChatPromptBuilder.clipAtWord('Food ₹500', 9), 'Food ₹500');
      expect(RagChatPromptBuilder.clipAtWord('', 0), '');
    });

    test('never splits an amount, at any length', () {
      // From the length of the first word up: below that it may hard-cut.
      for (var max = 4; max <= amountText.length; max++) {
        final clipped = RagChatPromptBuilder.clipAtWord(amountText, max);
        expect(clipped.length, lessThanOrEqualTo(max), reason: 'max $max');
        expect(amountText, startsWith(clipped), reason: 'max $max');
        expect(
          _amounts(clipped).every(_amounts(amountText).contains),
          isTrue,
          reason: 'max $max cut an amount: "$clipped"',
        );
      }
    });

    test('never cuts inside a word of a date, at any length', () {
      final words = dateText.split(' ').toSet();
      for (var max = 4; max <= dateText.length; max++) {
        final clipped = RagChatPromptBuilder.clipAtWord(dateText, max);
        expect(clipped.length, lessThanOrEqualTo(max), reason: 'max $max');
        expect(
          clipped.split(' ').every(words.contains),
          isTrue,
          reason: 'max $max cut a word: "$clipped"',
        );
      }
    });

    test('keeps a date whole or drops it whole, at any length', () {
      // A date clipped to "Aug 2," loses its year, the very ambiguity the
      // year-in-date change removes from chunks.
      for (var max = 4; max <= dateText.length; max++) {
        final clipped = RagChatPromptBuilder.clipAtWord(dateText, max);
        final hasWholeDate = clipped.contains('Aug 2, 2026');
        final hasDatePart = clipped.contains('Aug');
        expect(
          !hasDatePart || hasWholeDate,
          isTrue,
          reason: 'max $max left part of a date: "$clipped"',
        );
      }
    });

    test('hard-cuts only when the first word is longer than the limit', () {
      expect(RagChatPromptBuilder.clipAtWord('₹1234567890 spent', 5), '₹1234');
      // The first word fits: cut at the space, never inside "spent".
      expect(RagChatPromptBuilder.clipAtWord('₹12,400 spent', 10), '₹12,400');
    });

    test('handles a zero or negative limit', () {
      expect(RagChatPromptBuilder.clipAtWord('₹12,400 spent', 0), '');
      expect(RagChatPromptBuilder.clipAtWord('₹12,400 spent', -3), '');
    });
  });

  group('word-boundary clipping in prompts', () {
    const longEntry =
        'Rent ₹12,400 on Jul 1, 2026; Food ₹3,250.50 across 14 transactions; '
        'Travel ₹980 on Jul 24, 2026; Bills ₹1,499 on Jul 5, 2026.';

    test('a long first entry is clipped without splitting any amount', () {
      final whole = _amounts(longEntry);
      for (var max = 20; max <= 130; max++) {
        final builder = RagChatPromptBuilder(maxContextLength: max);
        final context = contextOf(
          builder.build(question: 'q', chunks: [chunk('a', longEntry)]),
        );
        expect(context.length, lessThanOrEqualTo(max), reason: 'max $max');
        expect(context, endsWith('…'), reason: 'max $max');
        expect(
          _amounts(context.replaceAll('…', '')).every(whole.contains),
          isTrue,
          reason: 'max $max cut an amount: "$context"',
        );
      }
    });

    test('long assistant turns are clipped at a word and end with …', () {
      const answer =
          'You spent ₹12,400 on Rent and ₹3,250.50 on Food in July 2026.';
      const builder = RagChatPromptBuilder(maxHistoryTurnLength: 30);
      final prompt = builder.build(
        question: 'q',
        chunks: const [],
        history: const [ChatTurn(text: answer, isUser: false)],
      );

      final line = prompt
          .split('\n')
          .singleWhere((l) => l.startsWith('Assistant: '));
      final clipped = line.substring('Assistant: '.length);
      expect(clipped, endsWith('…'));
      final body = clipped.substring(0, clipped.length - 1);
      expect(body.length, lessThanOrEqualTo(30));
      expect(answer, startsWith(body));
      // Cut on a word boundary: the next source character is whitespace.
      expect(answer[body.length], ' ');
      expect(body, 'You spent ₹12,400 on Rent and');
    });
  });
}

/// Every rupee amount token in [text] (for example `₹12,400`), without
/// trailing punctuation that only ends a sentence.
Set<String> _amounts(String text) => RegExp(r'₹[0-9][0-9,.]*')
    .allMatches(text)
    .map((m) => m.group(0)!.replaceAll(RegExp(r'[.,]+$'), ''))
    .toSet();
