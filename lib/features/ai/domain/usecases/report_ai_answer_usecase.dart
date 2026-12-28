import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/ai_answer_report.dart';
import '../repositories/ai_report_repository.dart';

/// Reports an assistant answer the user flagged in the chat.
class ReportAiAnswerUseCase {
  const ReportAiAnswerUseCase(this.repository);

  final AiReportRepository repository;

  Future<Either<Failure, void>> call(AiAnswerReport report) =>
      repository.submit(report);
}
