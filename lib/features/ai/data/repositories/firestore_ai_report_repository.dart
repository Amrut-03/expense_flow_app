import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/ai_answer_report.dart';
import '../../domain/repositories/ai_report_repository.dart';

/// Writes reports to the write-only `ai_reports` collection (see
/// firestore.rules). Only what the user saw is sent: the question, the
/// answer, the reason and which mode wrote it. Nothing else from their data.
class FirestoreAiReportRepository implements AiReportRepository {
  FirestoreAiReportRepository({
    required this.firestore,
    required this.getUid,
    this.writeTimeout = const Duration(seconds: 5),
  });

  final FirebaseFirestore firestore;
  final String? Function() getUid;

  /// How long to wait for the server. Offline, Firestore keeps the write and
  /// sends it once connected, so a timeout still counts as submitted.
  final Duration writeTimeout;

  static const collection = 'ai_reports';

  /// Limits enforced by firestore.rules.
  static const maxQuestionLength = 1000;
  static const maxAnswerLength = 4000;

  @override
  Future<Either<Failure, void>> submit(AiAnswerReport report) async {
    final uid = getUid();
    if (uid == null || uid.isEmpty) {
      return const Left(ServerFailure('Sign in to report an answer.'));
    }
    // firestore.rules rejects an empty answer; once queued offline that
    // rejection would be silent, so refuse it here.
    if (report.answer.trim().isEmpty) {
      return const Left(ServerFailure('There is no answer to report.'));
    }

    Future<Object?>? write;
    try {
      write = firestore.collection(collection).add({
        'uid': uid,
        'question': _clip(report.question, maxQuestionLength),
        'answer': _clip(report.answer, maxAnswerLength),
        'reason': report.reason.name,
        'mode': report.generative ? 'generative' : 'facts',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await write.timeout(writeTimeout);
      return const Right(null);
    } on TimeoutException {
      // Queued by Firestore's offline cache; it is sent when back online.
      unawaited(write?.then((_) {}, onError: (_) {}));
      return const Right(null);
    } on FirebaseException catch (e) {
      return Left(ServerFailure(e.message ?? e.code));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  /// Cuts [text] to at most [max] UTF-16 units without splitting a
  /// surrogate pair (an emoji or other non-BMP character).
  static String _clip(String text, int max) {
    if (text.length <= max) return text;
    var end = max;
    final last = text.codeUnitAt(end - 1);
    if (last >= 0xD800 && last <= 0xDBFF) end--;
    return text.substring(0, end);
  }
}
