import 'package:expense_flow_app/core/logging/ai_perf.dart';
import 'dart:async';

import 'package:expense_flow_app/core/logging/app_log_buffer.dart';
import 'package:expense_flow_app/features/ai/domain/entities/chat_turn.dart';
import 'package:expense_flow_app/features/ai/domain/entities/answer_chart.dart';
import 'package:expense_flow_app/features/ai/domain/usecases/ask_question_usecase.dart';
import 'package:expense_flow_app/features/ai/domain/usecases/build_answer_chart_usecase.dart';
import 'package:expense_flow_app/features/ai/domain/usecases/embed_pending_chunks_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'chat_event.dart';
import 'chat_state.dart';
import '../utils/ai_error_message.dart';

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  ChatBloc({
    required this.askQuestion,
    EmbedPendingChunksUseCase? embedPendingChunks,
    this.buildChart,
  }) : super(const ChatInitial()) {
    _embedPendingChunks = embedPendingChunks;
    _warmUpEmbeddingIndex();
    on<SendQuestion>(_onSend);
    on<RetryQuestion>(_onRetry);
  }

  final AskQuestionUseCase askQuestion;

  /// Attaches a data chart to answers about trends / breakdowns / budgets.
  final BuildAnswerChartUseCase? buildChart;
  EmbedPendingChunksUseCase? _embedPendingChunks;

  bool _warmUpStarted = false;

  /// Kicks off a background pass that embeds any chunks that still lack
  /// vectors. Fire-and-forget: the first answer may rely on lexical
  /// retrieval, but once the pass completes later questions use the full
  /// semantic index. Failures never surface to the user.
  ///
  /// If the pass throws before finishing (for example the MiniLM model
  /// could not be initialised on the first attempt), [_warmUpStarted] is
  /// reset so a later question triggers a retry instead of leaving the chat
  /// permanently on the lexical fallback.
  void _warmUpEmbeddingIndex() {
    final embedPendingChunks = _embedPendingChunks;
    if (embedPendingChunks == null || _warmUpStarted) return;
    _warmUpStarted = true;

    unawaited(() async {
      try {
        final sw = Stopwatch()..start();
        aiPerf('embedding warm-up start');
        final p = await embedPendingChunks();
        aiPerf(
          'embedding warm-up done ${sw.elapsedMilliseconds}ms, ${p.total} chunks',
        );
      } catch (error, stackTrace) {
        _warmUpStarted = false;
        AppLogBuffer.instance.captureError(
          'chat.embeddingWarmUp',
          error,
          stackTrace,
        );
      }
    }());
  }

  /// Minimum interval between streamed-answer UI updates.
  static const _streamFrame = Duration(milliseconds: 80);

  final List<ChatMessage> _conversation = [];

  bool _isSending = false;

  Future<void> _onSend(SendQuestion event, Emitter<ChatState> emit) async {
    final question = event.question.trim();
    if (question.isEmpty || _isSending) return;

    _isSending = true;
    try {
      _conversation.add(ChatMessage(text: question, isUser: true));
      emit(ChatLoading(List.unmodifiable(_conversation)));
      await _streamAnswer(question, emit);
    } finally {
      _isSending = false;
    }
  }

  Future<void> _onRetry(RetryQuestion event, Emitter<ChatState> emit) async {
    if (_isSending) return;

    // Find the last user question, dropping any trailing assistant message
    // (the previous error) so the retry re-answers in place.
    final lastUserIndex = _conversation.lastIndexWhere((m) => m.isUser);
    if (lastUserIndex < 0) return;

    final question = _conversation[lastUserIndex].text;
    _conversation.removeRange(lastUserIndex + 1, _conversation.length);

    _isSending = true;
    try {
      emit(ChatLoading(List.unmodifiable(_conversation)));
      await _streamAnswer(question, emit);
    } finally {
      _isSending = false;
    }
  }

  Future<void> _streamAnswer(String question, Emitter<ChatState> emit) async {
    try {
      // The question being answered is always the last message; everything
      // before it is prior conversational context.
      final history = _conversation
          .take(_conversation.length - 1)
          .map((m) => ChatTurn(text: m.text, isUser: m.isUser))
          .toList();

      final tokens = <String>[];
      final sw = Stopwatch()..start();
      aiPerf('question (${question.length} chars)');
      // Rebuilding the chat on every token steals CPU from the on-device
      // model on low-end phones, so the streamed text is refreshed at most
      // every [_streamFrame]; the full answer is emitted when it completes.
      final sinceEmit = Stopwatch()..start();
      await for (final rawToken in askQuestion(question, history: history)) {
        tokens.add(rawToken);
        if (tokens.length > 1 && sinceEmit.elapsed < _streamFrame) continue;
        sinceEmit.reset();
        emit(
          ChatAnswer(
            conversation: List.unmodifiable(_conversation),
            tokens: List.unmodifiable(tokens),
          ),
        );
      }

      aiPerf('answer complete ${sw.elapsedMilliseconds}ms');
      final answer = ChatBloc.cleanAnswer(tokens.join());
      if (answer.isEmpty) {
        _conversation.add(
          const ChatMessage(
            text:
                'Sorry, I couldn\'t find anything to answer that with. '
                'Please try rephrasing your question.',
            isUser: false,
          ),
        );
      } else {
        _conversation.add(
          ChatMessage(
            text: answer,
            isUser: false,
            chart: await _chartFor(question),
          ),
        );
      }
      emit(
        ChatAnswer(
          conversation: List.unmodifiable(_conversation),
          tokens: const [],
        ),
      );
    } catch (e) {
      AppLogBuffer.instance.captureError('chat.answer', e, StackTrace.current);
      final message = aiFriendlyError(e);
      _conversation.add(ChatMessage(text: message, isUser: false));
      emit(
        ChatError(
          conversation: List.unmodifiable(_conversation),
          message: message,
        ),
      );
    }
  }

  /// Never fails the answer: a chart is a bonus.
  Future<AnswerChart?> _chartFor(String question) async {
    final build = buildChart;
    if (build == null) return null;
    try {
      return await build(question);
    } catch (e, st) {
      AppLogBuffer.instance.captureError('chat.chart', e, st);
      return null;
    }
  }

  /// Removes the literal `\n` sequences that small on-device models emit
  /// instead of real line breaks, so answers render on a single clean line.
  static String cleanAnswer(String raw) {
    return raw
        .replaceAll(r'\n\n', ' ')
        .replaceAll(r'\n', ' ')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
  }
}
