import 'package:intl/intl.dart';

import '../../entities/chat_turn.dart';
import '../../entities/retrieved_chunk.dart';
import 'chat_prompt_builder.dart';

/// Retrieval-augmented prompt builder for the Gemma chat model.
///
/// Composes a system instruction, the retrieved context entries, and the
/// user's question into a single prompt.
///
/// The on-device model has a ~1280-token context window shared by the
/// prompt AND the answer, so every part is budgeted: a short instruction
/// (~110 tokens), [maxContextLength] characters of context (~550 tokens; `₹`
/// amounts and numbers tokenise poorly), [maxHistoryTurns] prior turns of at
/// most [maxHistoryTurnLength] characters each, and the question. That leaves
/// room for the answer. Sending more makes prefill slow and truncates the
/// input or the answer.
///
/// The instruction is returned separately via [systemInstruction] so the
/// model receives it as its system message (chat-instruct models follow a
/// system message far more reliably than an instruction buried in the user
/// turn); [build] produces only the user-facing payload (context, prior
/// conversation, and the question).
class RagChatPromptBuilder implements ChatPromptBuilder {
  const RagChatPromptBuilder({
    this.systemInstruction = defaultSystemInstruction,
    this.maxContextLength = defaultMaxContextLength,
    this.maxHistoryTurns = defaultMaxHistoryTurns,
    this.maxHistoryTurnLength = defaultMaxHistoryTurnLength,
    this.now = _systemNow,
  }) : assert(maxContextLength > 0),
       assert(maxHistoryTurns >= 0),
       assert(maxHistoryTurnLength > 0);

  /// Default instruction: answer only from the Context, in the second
  /// person. Kept short on purpose; every token here is re-read on every
  /// question. No worked examples: the 0.5B model copies an example's
  /// amounts into answers as if they were the user's data.
  static const String defaultSystemInstruction =
      'You are ExpenseFlow, an assistant that analyzes the user\'s expense '
      'data. Answer the question using ONLY the Context. Never invent '
      'amounts, merchants, categories or dates. If the Context lacks the '
      'answer, say you don\'t know. The spending is the user\'s, not yours: '
      'say "you"/"your", never "I"/"my". Never recommend investments, '
      'loans, insurance or tax claims. Reply in 1-3 short plain-text '
      'sentences.';

  /// Default cap on how many context characters are included in the prompt.
  static const int defaultMaxContextLength = 1800;

  /// Default cap on how many prior conversation turns are included.
  static const int defaultMaxHistoryTurns = 2;

  /// Default cap on the characters kept from each prior turn.
  static const int defaultMaxHistoryTurnLength = 240;

  /// Instruction prefix given to the model.
  @override
  final String systemInstruction;

  /// Maximum number of context characters rendered into the prompt.
  final int maxContextLength;

  /// Maximum number of prior conversation turns rendered into the prompt.
  final int maxHistoryTurns;

  /// Maximum characters kept from each prior turn; longer turns are cut.
  final int maxHistoryTurnLength;

  /// Clock for the `Today:` line, so "this month" and "last month" resolve
  /// to real dates. Injectable for tests.
  final DateTime Function() now;

  static DateTime _systemNow() => DateTime.now();

  @override
  String build({
    required String question,
    required List<RetrievedChunk> chunks,
    List<ChatTurn> history = const [],
  }) {
    final context = _buildContext(chunks);
    final conversation = _buildConversation(history);

    final today = DateFormat('d MMM yyyy', 'en_US').format(now());
    final buffer = StringBuffer('Today: $today\n\nContext:\n$context')
      ..writeln();

    if (conversation.isNotEmpty) {
      buffer
        ..writeln()
        ..write('Conversation:\n$conversation')
        ..writeln();
    }

    buffer
      ..writeln()
      ..write('Question: $question');

    return buffer.toString();
  }

  /// Serialises [history] into a labelled transcript of prior exchanges.
  ///
  /// Each turn is prefixed with `User:` or `Assistant:` so the model can
  /// distinguish speakers. Keeps at most [maxHistoryTurns] turns so long
  /// sessions do not overflow the context window.
  String _buildConversation(List<ChatTurn> history) {
    if (maxHistoryTurns == 0) return '';
    final turns = history.length > maxHistoryTurns
        ? history.sublist(history.length - maxHistoryTurns)
        : history;

    return turns
        .map((turn) {
          final speaker = turn.isUser ? 'User' : 'Assistant';
          final text = turn.text.trim();
          final clipped = text.length > maxHistoryTurnLength
              ? '${clipAtWord(text, maxHistoryTurnLength)}…'
              : text;
          return '$speaker: $clipped';
        })
        .join('\n');
  }

  /// Serialises [chunks] (best first) into context entries, honouring
  /// [maxContextLength].
  ///
  /// Whole entries only: an entry that no longer fits is skipped (a later,
  /// shorter one may still fit) rather than cut mid-sentence, which tends to
  /// produce half an amount or a dangling date. Only the first entry is ever
  /// shortened, so the best match always makes it in, and then only at a
  /// word boundary so no amount or date is cut in half.
  String _buildContext(List<RetrievedChunk> chunks) {
    final buffer = StringBuffer();
    var remaining = maxContextLength;

    for (final result in chunks) {
      final entry = '[${result.chunk.chunkType}] ${result.chunk.text}';
      if (entry.length + 1 <= remaining) {
        buffer.writeln(entry);
        remaining -= entry.length + 1;
      } else if (buffer.isEmpty) {
        buffer.write(clipAtWord(entry, remaining - 1));
        buffer.write('…');
        break;
      }
    }

    return buffer.toString().trimRight();
  }

  /// The longest prefix of [text] no longer than [maxLength] that ends at a
  /// word boundary, so an amount like `₹12,400` or a date is never cut in
  /// half. Falls back to a hard cut only when the first word alone is longer
  /// than [maxLength].
  static String clipAtWord(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    if (maxLength <= 0) return '';
    final cut = text.lastIndexOf(RegExp(r'\s'), maxLength);
    if (cut <= 0) return text.substring(0, maxLength);
    // Chunk dates ("Aug 2, 2026") contain spaces, so a word cut can leave
    // "Aug" or "Aug 2," without its year. Drop such a partial date whole.
    return text
        .substring(0, cut)
        .replaceFirst(_partialDateAtEnd, '')
        .trimRight();
  }

  static final RegExp _partialDateAtEnd = RegExp(
    r'\s*\b(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)(\s+\d{1,2},?)?$',
  );
}
