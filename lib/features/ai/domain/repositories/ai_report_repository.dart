import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/ai_answer_report.dart';

/// Sends [AiAnswerReport]s for review.
abstract interface class AiReportRepository {
  Future<Either<Failure, void>> submit(AiAnswerReport report);
}
