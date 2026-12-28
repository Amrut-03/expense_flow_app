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

  test('truncates the best entry when even it does not fit', () {
    const builder = RagChatPromptBuilder(maxContextLength: 20);
    final prompt = builder.build(
      question: 'q',
      chunks: [chunk('a', 'z' * 100)],
    );
    expect(contextOf(prompt).length, 20);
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
}
