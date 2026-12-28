// firestore.rules grants exactly the deletes FirestoreAccountDataEraser
// needs, and no more.
//
// This is a TEXT check of firestore.rules, not an evaluation: it does not
// run the Firestore emulator, so it cannot prove the rules compile or that a
// request is allowed. It catches the grants going missing or widening.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Drops `//` comments so they cannot satisfy or break a check.
String _code(String text) => text
    .split('\n')
    .map((line) {
      final i = line.indexOf('//');
      return i < 0 ? line : line.substring(0, i);
    })
    .join('\n');

/// Collapses whitespace so checks don't depend on line breaks.
String _flat(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

/// The body of the first `{ ... }` after [header], found by brace count.
String _block(String rules, String header) {
  final start = rules.indexOf(header);
  if (start < 0) fail('no "$header" in firestore.rules');
  expect(rules.indexOf(header, start + 1), -1, reason: '"$header" twice');
  final open = rules.indexOf('{', start + header.length);
  var depth = 0;
  for (var i = open; i < rules.length; i++) {
    if (rules[i] == '{') depth++;
    if (rules[i] == '}') depth--;
    if (depth == 0) return rules.substring(open + 1, i);
  }
  fail('unbalanced braces after "$header"');
}

/// `allow a, b: cond;` statements directly in [block] (not nested matches),
/// as method list -> flattened condition.
Map<String, String> _allows(String block) {
  // Remove nested match blocks first.
  var top = block;
  while (true) {
    final m = RegExp(r'match\s+/\S+\s*\{').firstMatch(top);
    if (m == null) break;
    var depth = 0;
    var end = m.end - 1;
    for (var i = m.end - 1; i < top.length; i++) {
      if (top[i] == '{') depth++;
      if (top[i] == '}') depth--;
      if (depth == 0) {
        end = i;
        break;
      }
    }
    top = top.substring(0, m.start) + top.substring(end + 1);
  }
  return {
    for (final m in RegExp(r'allow\s+([a-z,\s]+):([^;]*);').allMatches(top))
      _flat(m.group(1)!): _flat(m.group(2)!).replaceFirst(RegExp(r'^if '), ''),
  };
}

List<String> _methods(Map<String, String> allows) => [
  for (final k in allows.keys) ...k.split(',').map((s) => s.trim()),
];

void main() {
  late String rules;

  setUpAll(() {
    rules = _code(File('firestore.rules').readAsStringSync());
  });

  group('users/{uid}/budget_alerts', () {
    test('owner may read and delete; nothing else', () {
      final allows = _allows(
        _block(rules, 'match /users/{uid}/budget_alerts/{alertId}'),
      );
      expect(_methods(allows).toSet(), {'read', 'delete'});
      final cond = allows.entries
          .firstWhere((e) => e.key.contains('delete'))
          .value;
      expect(cond, contains('request.auth != null'));
      expect(cond, contains('request.auth.uid == uid'));
    });
  });

  group('groups: last member clears the history', () {
    late String groups;

    setUp(() => groups = _block(rules, 'match /groups/{groupId}'));

    test('isLastMember means "the only member is the caller"', () {
      final fn = _flat(_block(rules, 'function isLastMember(groupId)'));
      expect(
        fn,
        'return signedIn() && groupDoc(groupId).data.memberUids == '
        '[request.auth.uid];',
      );
    });

    test('expenses: creator, owner or last member may delete', () {
      final allows = _allows(_block(groups, 'match /expenses/{expenseId}'));
      expect(_methods(allows).toSet(), {'read', 'create', 'delete'});
      final del = allows['delete']!;
      expect(del, startsWith('isGroupMember(groupId) && ('));
      expect(del, contains('resource.data.createdBy == request.auth.uid'));
      expect(
        del,
        contains('groupDoc(groupId).data.ownerUid == request.auth.uid'),
      );
      expect(del, contains('|| isLastMember(groupId)'));
    });

    test('settlements: only the last member may delete; no update', () {
      final allows = _allows(
        _block(groups, 'match /settlements/{settlementId}'),
      );
      expect(_methods(allows).toSet(), {'read', 'create', 'delete'});
      expect(allows['delete'], 'isLastMember(groupId)');
    });

    test('the group itself: only the last member may delete', () {
      final allows = _allows(groups);
      expect(
        allows['delete'],
        'signedIn() && resource.data.memberUids == [request.auth.uid]',
      );
    });
  });

  test('groupInvites: a member may delete (eraser deletes it before the '
      'group, while still a member)', () {
    final allows = _allows(_block(rules, 'match /groupInvites/{code}'));
    expect(allows['delete'], 'isGroupMember(resource.data.groupId)');
    expect(_methods(allows), isNot(contains('list')));
    expect(_methods(allows), isNot(contains('read')));
  });
}
