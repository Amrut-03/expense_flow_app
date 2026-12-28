import '../../entities/chat_turn.dart';
import '../../entities/retrieved_chunk.dart';
import '../chat/chat_prompt_builder.dart';
import '../gemma/gemma_manager.dart';
import 'device_capability.dart';

/// Produces the answer to a question from already-retrieved context.
abstract interface class AnswerStrategy {
  Stream<String> answer({
    required String question,
    required List<RetrievedChunk> chunks,
    List<ChatTurn> history,
  });
}

/// Full on-device LLM answer via Gemma.
class GemmaAnswerStrategy implements AnswerStrategy {
  GemmaAnswerStrategy({required this.promptBuilder, required this.gemma});

  final ChatPromptBuilder promptBuilder;
  final GemmaManager gemma;

  @override
  Stream<String> answer({
    required String question,
    required List<RetrievedChunk> chunks,
    List<ChatTurn> history = const [],
  }) async* {
    final prompt = promptBuilder.build(
      question: question,
      chunks: chunks,
      history: history,
    );
    final tokens = await gemma.generateResponse(
      prompt,
      systemInstruction: promptBuilder.systemInstruction,
    );
    yield* tokens;
  }
}

/// "Lite mode": no LLM. Answers with the most relevant facts retrieved from
/// the user's own data. Runs on any device, instantly, with zero RAM cost.
class TemplateAnswerStrategy implements AnswerStrategy {
  const TemplateAnswerStrategy({this.maxFacts = 4, this.note = liteNote});

  final int maxFacts;

  /// Explains why the answer is a list of facts, shown after them.
  final String note;

  static const liteNote =
      '(Lite mode: your phone has limited memory, so I\'m showing the '
      'matching facts from your data instead of a written answer.)';

  /// [note] for when the on-device model simply isn't downloaded yet.
  static const modelMissingNote =
      '(Download the AI model above to get written answers. Until then I\'m '
      'showing the matching facts from your data.)';

  /// [note] for builds without the on-device model (FeatureFlags
  /// .generativeAi off): every figure shown comes straight from the user's
  /// data, so the note says only that, not that the phone is lacking.
  static const factsOnlyNote =
      '(These are the matching entries from your data, with figures as '
      'recorded.)';

  static const nothingFound =
      'I couldn\'t find anything in your expenses that matches that. '
      'Try asking about a category, a month, a merchant or a budget.';

  @override
  Stream<String> answer({
    required String question,
    required List<RetrievedChunk> chunks,
    List<ChatTurn> history = const [],
  }) async* {
    final facts = <String>[];
    for (final c in chunks) {
      final text = c.chunk.text.trim();
      if (text.isNotEmpty && !facts.contains(text)) facts.add(text);
      if (facts.length == maxFacts) break;
    }

    if (facts.isEmpty) {
      yield nothingFound;
      return;
    }

    yield 'Here\'s what I found in your data:\n';
    for (final fact in facts) {
      yield '• $fact\n';
    }
    yield '\n$note';
  }
}

/// Uses [primary] (Gemma) when the device has enough RAM, otherwise
/// [fallback]. Also falls back when the primary fails before emitting
/// anything (model missing, out of memory, engine error); failures midway
/// through an answer are surfaced, since the user has already seen part of
/// it.
class AdaptiveAnswerStrategy implements AnswerStrategy {
  AdaptiveAnswerStrategy({
    required this.primary,
    required this.fallback,
    required this.device,
    this.modelMissingFallback,
    this.minRamMb = defaultMinRamMb,
    this.onFallback,
  });

  /// Phones sold as "3 GB" report ~2.7–2.9 GB.
  static const int defaultMinRamMb = 3000;

  final AnswerStrategy primary;
  final AnswerStrategy fallback;
  final DeviceCapability device;

  /// Used instead of [fallback] when the primary fails because no model is
  /// installed yet ([AiModelNotInstalledException]), so the user isn't told
  /// their phone lacks memory. Defaults to [fallback].
  final AnswerStrategy? modelMissingFallback;

  /// Below this, Gemma is skipped.
  final int minRamMb;

  /// Diagnostics hook (e.g. logging) when the fallback is used.
  final void Function(Object reason)? onFallback;

  bool? _capable;

  Future<bool> _isCapable() async {
    final cached = _capable;
    if (cached != null) return cached;
    final ram = await device.totalRamMb();
    // Unknown RAM: try Gemma and rely on the error fallback.
    return _capable = ram == null || ram >= minRamMb;
  }

  @override
  Stream<String> answer({
    required String question,
    required List<RetrievedChunk> chunks,
    List<ChatTurn> history = const [],
  }) async* {
    if (!await _isCapable()) {
      onFallback?.call('low-ram');
      yield* fallback.answer(
        question: question,
        chunks: chunks,
        history: history,
      );
      return;
    }

    var emitted = false;
    try {
      await for (final token in primary.answer(
        question: question,
        chunks: chunks,
        history: history,
      )) {
        emitted = true;
        yield token;
      }
    } catch (error) {
      if (emitted) rethrow;
      onFallback?.call(error);
      final useFallback = error is AiModelNotInstalledException
          ? (modelMissingFallback ?? fallback)
          : fallback;
      yield* useFallback.answer(
        question: question,
        chunks: chunks,
        history: history,
      );
    }
  }
}
