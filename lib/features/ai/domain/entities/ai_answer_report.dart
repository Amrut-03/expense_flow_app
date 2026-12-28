import 'package:equatable/equatable.dart';

/// Why the user reported an assistant answer.
enum AiReportReason { wrongFigures, offensive, givesAdvice, other }

/// An assistant answer the user flagged from the chat, sent to the developer
/// for review (Google Play's AI-generated content policy requires an in-app
/// way to report or flag it).
class AiAnswerReport extends Equatable {
  const AiAnswerReport({
    required this.question,
    required this.answer,
    required this.reason,
    required this.generative,
  });

  /// The user's question the answer replied to ('' if there was none).
  final String question;

  /// The answer exactly as shown.
  final String answer;

  final AiReportReason reason;

  /// Whether the on-device model wrote the answer (false: facts-only mode).
  final bool generative;

  @override
  List<Object?> get props => [question, answer, reason, generative];
}
