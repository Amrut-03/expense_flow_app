// The ai_reports block in firestore.rules agrees with what the app writes.
//
// This is a TEXT check of firestore.rules, not an evaluation of the rules:
// it does not run the Firestore emulator, so it cannot prove the rules
// compile or that a given request is allowed or denied. It catches drift
// between the repository and the rules (a renamed field, a new reason, a
// changed size limit), an accidental update grant, and read/delete grants
// that reach other users' reports.

import 'dart:io';

import 'package:expense_flow_app/features/ai/data/repositories/firestore_ai_report_repository.dart';
import 'package:expense_flow_app/features/ai/domain/entities/ai_answer_report.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// The body of `match /ai_reports/{reportId} { ... }`, found by brace count.
String _aiReportsBlock(String rules) {
  const header = 'match /ai_reports/{reportId}';
  final start = rules.indexOf(header);
  if (start < 0) fail('no "$header" block in firestore.rules');
  expect(
    rules.indexOf(header, start + 1),
    -1,
    reason: 'ai_reports must be matched once',
  );
  final open = rules.indexOf('{', start + header.length);
  var depth = 0;
  for (var i = open; i < rules.length; i++) {
    if (rules[i] == '{') depth++;
    if (rules[i] == '}') depth--;
    if (depth == 0) return rules.substring(open + 1, i);
  }
  fail('unbalanced braces after "$header"');
}

/// Drops `//` comments so they cannot satisfy or break a check.
String _code(String block) => block
    .split('\n')
    .map((line) {
      final i = line.indexOf('//');
      return i < 0 ? line : line.substring(0, i);
    })
    .join('\n');

/// Quoted strings inside the first `[...]` after [anchor].
List<String> _listAfter(String block, String anchor) {
  final at = block.indexOf(anchor);
  if (at < 0) fail('"$anchor" not found in the ai_reports block');
  final open = block.indexOf('[', at);
  final close = block.indexOf(']', open);
  return RegExp(
    r"'([^']*)'",
  ).allMatches(block.substring(open, close)).map((m) => m.group(1)!).toList();
}

void main() {
  late String block;

  setUpAll(() {
    block = _code(_aiReportsBlock(File('firestore.rules').readAsStringSync()));
  });

  test('allows create, plus read and delete of own reports; never update '
      'or write', () {
    final allows = RegExp(r'allow\s+([a-z,\s]+):')
        .allMatches(block)
        .expand((m) => m.group(1)!.split(','))
        .map((s) => s.trim())
        .toList();
    expect(allows..sort(), ['create', 'delete', 'read']);
  });

  test(
    'read and delete are scoped to resource.data.uid == request.auth.uid',
    () {
      final grant = RegExp(
        r'allow\s+read\s*,\s*delete\s*:\s*if([^;]*);',
      ).firstMatch(block);
      expect(grant, isNotNull, reason: 'one "allow read, delete" statement');
      final cond = grant!.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim();
      expect(
        cond,
        'request.auth != null && resource.data.uid == request.auth.uid',
      );
    },
  );

  test('no nested match under ai_reports', () {
    expect(block, isNot(contains('match ')));
  });

  test('no catch-all match elsewhere could grant access to ai_reports', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, isNot(contains('{document=**}')));
    expect(RegExp(r'match\s+/\{[^}]+\}\s*\{').hasMatch(rules), isFalse);
  });

  test('requires sign-in and uid == request.auth.uid', () {
    expect(block, contains('request.auth != null'));
    expect(block, contains('request.resource.data.uid == request.auth.uid'));
  });

  test('whitelists exactly the six fields the repository writes', () async {
    final whitelist = _listAfter(block, 'keys().hasOnly(');

    // What the repository actually writes, read back from a fake store.
    final firestore = FakeFirebaseFirestore();
    await FirestoreAiReportRepository(
      firestore: firestore,
      getUid: () => 'alice',
    ).submit(
      const AiAnswerReport(
        question: 'q',
        answer: 'a',
        reason: AiReportReason.other,
        generative: true,
      ),
    );
    final written =
        (await firestore
                .collection(FirestoreAiReportRepository.collection)
                .get())
            .docs
            .single
            .data()
            .keys
            .toSet();

    expect(whitelist, hasLength(6));
    expect(whitelist.toSet(), written);
    expect(written, {
      'uid',
      'question',
      'answer',
      'reason',
      'mode',
      'createdAt',
    });
  });

  test('size limits match the repository clipping', () {
    expect(
      block,
      contains(
        'request.resource.data.question.size() <= '
        '${FirestoreAiReportRepository.maxQuestionLength}',
      ),
    );
    expect(
      block,
      contains(
        'request.resource.data.answer.size() <= '
        '${FirestoreAiReportRepository.maxAnswerLength}',
      ),
    );
    expect(block, contains('request.resource.data.question is string'));
    expect(block, contains('request.resource.data.answer is string'));
  });

  test('reason enum matches AiReportReason', () {
    expect(
      _listAfter(block, 'request.resource.data.reason in').toSet(),
      AiReportReason.values.map((r) => r.name).toSet(),
    );
  });

  test('mode enum matches the repository mapping', () {
    expect(_listAfter(block, 'request.resource.data.mode in').toSet(), {
      'generative',
      'facts',
    });
  });

  test('createdAt must be the server time', () {
    expect(block, contains('request.resource.data.createdAt == request.time'));
  });
}
