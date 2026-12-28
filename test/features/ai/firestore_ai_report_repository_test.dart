// FirestoreAiReportRepository: what a "Report this answer" writes, and when
// it counts as sent.
//
// Field names and values are checked against fake_cloud_firestore. The
// failure and timeout paths need control over the Future returned by add(),
// which fake_cloud_firestore cannot hook for add(), so those use mocktail.

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_flow_app/core/error/failures.dart';
import 'package:expense_flow_app/features/ai/data/repositories/firestore_ai_report_repository.dart';
import 'package:expense_flow_app/features/ai/domain/entities/ai_answer_report.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirestore extends Mock implements FirebaseFirestore {}

// CollectionReference is marked @sealed for app code; implementing it in a
// test double is the only way to control add()'s Future without changing lib/.
// ignore: subtype_of_sealed_class
class _MockCollection extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

/// A real document reference to complete add() with.
DocumentReference<Map<String, dynamic>> _docRef() =>
    FakeFirebaseFirestore().collection('ai_reports').doc('r1');

/// The keys the repository writes. firestore_rules_ai_reports_test.dart
/// checks the rules whitelist against this same set.
const writtenKeys = {
  'uid',
  'question',
  'answer',
  'reason',
  'mode',
  'createdAt',
};

AiAnswerReport _report({
  String question = 'How much did I spend on food in March?',
  String answer = 'You spent ₹4,250.50 on Food in March 2026.',
  AiReportReason reason = AiReportReason.wrongFigures,
  bool generative = false,
}) => AiAnswerReport(
  question: question,
  answer: answer,
  reason: reason,
  generative: generative,
);

/// Fails if [s] has a lone (unpaired) UTF-16 surrogate.
void _expectWellFormed(String s) {
  for (var i = 0; i < s.length; i++) {
    final u = s.codeUnitAt(i);
    if (u >= 0xD800 && u <= 0xDBFF) {
      final ok =
          i + 1 < s.length &&
          s.codeUnitAt(i + 1) >= 0xDC00 &&
          s.codeUnitAt(i + 1) <= 0xDFFF;
      expect(ok, isTrue, reason: 'lone high surrogate at $i');
      i++;
    } else {
      expect(
        u < 0xDC00 || u > 0xDFFF,
        isTrue,
        reason: 'lone low surrogate at $i',
      );
    }
  }
}

void main() {
  group('with fake_cloud_firestore', () {
    late FakeFirebaseFirestore firestore;
    late String? uid;
    late FirestoreAiReportRepository repo;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      uid = 'alice';
      repo = FirestoreAiReportRepository(
        firestore: firestore,
        getUid: () => uid,
      );
    });

    Future<List<Map<String, dynamic>>> stored() async =>
        (await firestore.collection('ai_reports').get()).docs
            .map((d) => d.data())
            .toList();

    test(
      'writes exactly the six whitelisted fields with the right values',
      () async {
        final result = await repo.submit(_report());

        expect(result.isRight(), isTrue);
        final docs = await stored();
        expect(docs, hasLength(1));
        final doc = docs.single;
        expect(doc.keys.toSet(), writtenKeys);
        expect(doc['uid'], 'alice');
        expect(doc['question'], 'How much did I spend on food in March?');
        expect(doc['answer'], 'You spent ₹4,250.50 on Food in March 2026.');
        expect(doc['reason'], 'wrongFigures');
        expect(doc['mode'], 'facts');
        // FieldValue.serverTimestamp() is stored as a Timestamp by the fake.
        expect(doc['createdAt'], isA<Timestamp>());
      },
    );

    test('collection name matches the rules block', () {
      expect(FirestoreAiReportRepository.collection, 'ai_reports');
    });

    test('generative true is written as mode "generative"', () async {
      await repo.submit(_report(generative: true));
      expect((await stored()).single['mode'], 'generative');
    });

    test('every reason is written as its enum name', () async {
      for (final reason in AiReportReason.values) {
        await repo.submit(_report(reason: reason));
      }
      final reasons = (await stored()).map((d) => d['reason']).toSet();
      expect(reasons, {'wrongFigures', 'offensive', 'givesAdvice', 'other'});
    });

    test('question is clipped to 1000 and answer to 4000 characters', () async {
      await repo.submit(_report(question: 'q' * 1500, answer: 'a' * 9000));
      final doc = (await stored()).single;
      expect(doc['question'], 'q' * 1000);
      expect(doc['answer'], 'a' * 4000);
    });

    test('text exactly at the limits is kept whole', () async {
      await repo.submit(_report(question: 'q' * 1000, answer: 'a' * 4000));
      final doc = (await stored()).single;
      expect((doc['question'] as String).length, 1000);
      expect((doc['answer'] as String).length, 4000);
    });

    test('Devanagari text is kept as written', () async {
      await repo.submit(
        _report(
          question: 'मार्च में खाने पर कितना खर्च हुआ?',
          answer: 'मार्च २०२६ मध्ये ₹४,२५०.५० खर्च झाला.',
        ),
      );
      final doc = (await stored()).single;
      expect(doc['question'], 'मार्च में खाने पर कितना खर्च हुआ?');
      expect(doc['answer'], 'मार्च २०२६ मध्ये ₹४,२५०.५० खर्च झाला.');
    });

    test(
      'an empty question (answer with no preceding ask) is written as ""',
      () async {
        await repo.submit(_report(question: ''));
        expect((await stored()).single['question'], '');
      },
    );

    test(
      'no signed-in user: Left(ServerFailure) and nothing written',
      () async {
        uid = null;
        final result = await repo.submit(_report());
        expect(result.fold((f) => f, (_) => null), isA<ServerFailure>());
        expect(await stored(), isEmpty);
      },
    );

    for (final empty in ['', '   ', '\n\t ']) {
      test(
        'answer ${empty.isEmpty ? 'empty' : 'whitespace-only'} '
        '(${empty.codeUnits}): Left(ServerFailure) and nothing written',
        () async {
          final result = await repo.submit(_report(answer: empty));
          expect(result.fold((f) => f, (_) => null), isA<ServerFailure>());
          expect(await stored(), isEmpty);
        },
      );
    }

    test('an emoji straddling the 4000-unit limit is dropped whole', () async {
      // 3999 ASCII units, then an emoji (2 UTF-16 units: 3999 and 4000), so
      // unit 4000 (index 3999) is the emoji's high surrogate.
      final answer = '${'a' * 3999}\u{1F4B8} more text';
      expect(answer.codeUnitAt(3999), inInclusiveRange(0xD800, 0xDBFF));

      await repo.submit(_report(answer: answer));

      final stored0 = (await stored()).single['answer'] as String;
      expect(stored0.length, 3999);
      expect(stored0, 'a' * 3999);
      _expectWellFormed(stored0);
    });

    test('an emoji ending exactly at the limit is kept', () async {
      final answer = '${'a' * 3998}\u{1F4B8}tail';
      await repo.submit(_report(answer: answer));
      final stored0 = (await stored()).single['answer'] as String;
      expect(stored0, '${'a' * 3998}\u{1F4B8}');
      expect(stored0.length, 4000);
      _expectWellFormed(stored0);
    });

    test(
      'an emoji straddling the 1000-unit question limit is dropped whole',
      () async {
        final question = '${'q' * 999}\u{1F600}?';
        await repo.submit(_report(question: question));
        final stored0 = (await stored()).single['question'] as String;
        expect(stored0.length, 999);
        expect(stored0, 'q' * 999);
        _expectWellFormed(stored0);
      },
    );

    test('empty uid: Left(ServerFailure) and nothing written', () async {
      uid = '';
      final result = await repo.submit(_report());
      expect(result.fold((f) => f, (_) => null), isA<ServerFailure>());
      expect(await stored(), isEmpty);
    });
  });

  group('with a mocked Firestore', () {
    late _MockFirestore firestore;
    late _MockCollection collection;

    setUp(() {
      firestore = _MockFirestore();
      collection = _MockCollection();
      when(() => firestore.collection('ai_reports')).thenReturn(collection);
    });

    FirestoreAiReportRepository repo({
      Duration timeout = const Duration(seconds: 5),
    }) => FirestoreAiReportRepository(
      firestore: firestore,
      getUid: () => 'alice',
      writeTimeout: timeout,
    );

    test(
      'FirebaseException from the write becomes Left(ServerFailure)',
      () async {
        when(() => collection.add(any())).thenAnswer(
          (_) => Future.error(
            FirebaseException(
              plugin: 'cloud_firestore',
              code: 'permission-denied',
              message: 'Missing or insufficient permissions.',
            ),
          ),
        );

        final result = await repo().submit(_report());

        final failure = result.fold((f) => f, (_) => null);
        expect(failure, isA<ServerFailure>());
        expect(failure!.message, 'Missing or insufficient permissions.');
      },
    );

    test('a non-Firebase error as a failed Future becomes Left', () async {
      when(
        () => collection.add(any()),
      ).thenAnswer((_) => Future.error(StateError('client is terminated')));

      final result = await repo().submit(_report());

      expect(result.fold((f) => f, (_) => null), isA<ServerFailure>());
    });

    test(
      'a non-Firebase error thrown synchronously by add() becomes Left',
      () async {
        when(() => collection.add(any())).thenThrow(
          ArgumentError('Invalid data. Nested arrays are not supported'),
        );

        // An escaping throw would fail this test before the expect.
        final result = await repo().submit(_report());

        expect(result.fold((f) => f, (_) => null), isA<ServerFailure>());
      },
    );

    test('a synchronous FirebaseException from add() becomes Left', () async {
      when(() => collection.add(any())).thenThrow(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );

      final result = await repo().submit(_report());

      expect(result.fold((f) => f.message, (_) => null), 'unavailable');
    });

    test('an empty answer never reaches add()', () async {
      final result = await repo().submit(_report(answer: '  '));
      expect(result.isLeft(), isTrue);
      verifyNever(() => collection.add(any()));
    });

    test(
      'FirebaseException without a message falls back to its code',
      () async {
        when(() => collection.add(any())).thenAnswer(
          (_) => Future.error(
            FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
          ),
        );

        final result = await repo().submit(_report());
        expect(result.fold((f) => f.message, (_) => null), 'unavailable');
      },
    );

    test(
      'a write slower than writeTimeout counts as sent (queued offline)',
      () async {
        final pending = Completer<DocumentReference<Map<String, dynamic>>>();
        when(() => collection.add(any())).thenAnswer((_) => pending.future);

        final result = await repo(
          timeout: const Duration(milliseconds: 10),
        ).submit(_report());

        expect(result.isRight(), isTrue);
        verify(() => collection.add(any())).called(1);

        // When the queued write finally completes, nothing else happens.
        pending.complete(_docRef());
        await Future<void>.delayed(Duration.zero);
      },
    );

    test(
      'a queued write that later fails does not raise an unhandled error',
      () async {
        final pending = Completer<DocumentReference<Map<String, dynamic>>>();
        when(() => collection.add(any())).thenAnswer((_) => pending.future);

        final result = await repo(
          timeout: const Duration(milliseconds: 10),
        ).submit(_report());
        expect(result.isRight(), isTrue);

        // An unhandled async error here would fail this test.
        pending.completeError(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));
      },
    );

    test(
      'the map passed to add() has the six keys and a serverTimestamp',
      () async {
        when(() => collection.add(any())).thenAnswer((_) async => _docRef());

        await repo().submit(_report(generative: true));

        final data =
            verify(() => collection.add(captureAny())).captured.single
                as Map<String, dynamic>;
        expect(data.keys.toSet(), writtenKeys);
        expect(data['createdAt'], isA<FieldValue>());
        expect(data['mode'], 'generative');
      },
    );
  });
}
