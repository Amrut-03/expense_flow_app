// FirestoreAccountDataEraser against fake_cloud_firestore: user A's data
// goes, user B's stays, and groups are left or deleted correctly.
//
// fake_cloud_firestore does not evaluate firestore.rules here, so these
// tests prove what the eraser asks for, not that the server would allow it
// (see firestore_rules_account_deletion_test.dart for the rule text checks).

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_flow_app/features/auth/data/datasources/firestore_account_data_eraser.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

const _a = 'user-a';
const _b = 'user-b';

/// Records the number of writes in every committed batch.
class _BatchSpyFirestore extends FakeFirebaseFirestore {
  final batchSizes = <int>[];

  @override
  WriteBatch batch() => _SpyBatch(super.batch(), batchSizes);
}

class _SpyBatch implements WriteBatch {
  _SpyBatch(this._inner, this._sizes);
  final WriteBatch _inner;
  final List<int> _sizes;
  int _count = 0;

  @override
  void delete(DocumentReference document) {
    _count++;
    _inner.delete(document);
  }

  @override
  void set<T>(DocumentReference<T> document, T data, [SetOptions? options]) {
    _count++;
    _inner.set(document, data, options);
  }

  @override
  void update<T>(DocumentReference<T> document, T data) {
    _count++;
    _inner.update(document, data);
  }

  @override
  Future<void> commit() {
    _sizes.add(_count);
    return _inner.commit();
  }
}

Future<int> _count(Query<Map<String, dynamic>> q) async =>
    (await q.get()).docs.length;

Future<void> _seedUser(FirebaseFirestore db, String uid, {int txns = 3}) async {
  for (var i = 0; i < txns; i++) {
    await db.collection('transactions').doc('$uid-t$i').set({
      'uid': uid,
      'amount': 100.5 + i,
    });
  }
  await db.collection('budgets').doc('$uid-food').set({
    'uid': uid,
    'limit': 5000,
  });
  await db.collection('ai_reports').doc('$uid-r1').set({
    'uid': uid,
    'question': 'q',
  });
  final user = db.collection('users').doc(uid);
  await user.collection('devices').doc('$uid-token').set({'platform': 'a'});
  await user.collection('budget_alerts').doc('$uid-alert').set({'pct': 80});
  await db.collection('settings').doc(uid).set({'currency': 'INR'});
}

void main() {
  late _BatchSpyFirestore db;
  late FirestoreAccountDataEraser eraser;

  setUp(() async {
    db = _BatchSpyFirestore();
    eraser = FirestoreAccountDataEraser(db);
    await _seedUser(db, _a);
    await _seedUser(db, _b);
  });

  test(
    'erases every per-user collection of A and leaves B untouched',
    () async {
      await eraser.eraseUserData(_a);

      for (final c in ['transactions', 'budgets', 'ai_reports']) {
        expect(
          await _count(db.collection(c).where('uid', isEqualTo: _a)),
          0,
          reason: '$c of A',
        );
      }
      expect(await _count(db.collection('users/$_a/devices')), 0);
      expect(await _count(db.collection('users/$_a/budget_alerts')), 0);
      expect((await db.collection('settings').doc(_a).get()).exists, isFalse);

      // B: exactly what was seeded.
      expect(
        await _count(db.collection('transactions').where('uid', isEqualTo: _b)),
        3,
      );
      expect(
        await _count(db.collection('budgets').where('uid', isEqualTo: _b)),
        1,
      );
      expect(
        await _count(db.collection('ai_reports').where('uid', isEqualTo: _b)),
        1,
      );
      expect(await _count(db.collection('users/$_b/devices')), 1);
      expect(await _count(db.collection('users/$_b/budget_alerts')), 1);
      final bSettings = await db.collection('settings').doc(_b).get();
      expect(bSettings.data(), {'currency': 'INR'});
    },
  );

  test(
    'a group with A as the only member is deleted with its history',
    () async {
      final group = db.collection('groups').doc('solo');
      await group.set({
        'ownerUid': _a,
        'memberUids': [_a],
        'members': {
          _a: {'name': 'A'},
        },
        'inviteCode': 'ABC234',
      });
      await group.collection('expenses').doc('e1').set({
        'createdBy': _a,
        'amount': 10,
      });
      await group.collection('settlements').doc('s1').set({
        'createdBy': _a,
        'amount': 5,
      });
      await db.collection('groupInvites').doc('ABC234').set({
        'groupId': 'solo',
        'createdBy': _a,
      });
      // An unrelated invite must survive.
      await db.collection('groupInvites').doc('ZZZ999').set({
        'groupId': 'other',
        'createdBy': _b,
      });

      await eraser.eraseUserData(_a);

      expect((await group.get()).exists, isFalse);
      expect(await _count(group.collection('expenses')), 0);
      expect(await _count(group.collection('settlements')), 0);
      expect((await db.doc('groupInvites/ABC234').get()).exists, isFalse);
      expect((await db.doc('groupInvites/ZZZ999').get()).exists, isTrue);
    },
  );

  test('a solo group without an invite code is still deleted', () async {
    await db.collection('groups').doc('solo').set({
      'ownerUid': _a,
      'memberUids': [_a],
      'members': {
        _a: {'name': 'A'},
      },
      'inviteCode': null,
    });

    await eraser.eraseUserData(_a);

    expect((await db.doc('groups/solo').get()).exists, isFalse);
  });

  test(
    'a shared group keeps its expenses; A is removed from the members',
    () async {
      final group = db.collection('groups').doc('flat');
      await group.set({
        'ownerUid': _b,
        'memberUids': [_a, _b],
        'members': {
          _a: {'name': 'A'},
          _b: {'name': 'B'},
        },
        'inviteCode': 'FLAT22',
        'name': 'Flat',
      });
      await group.collection('expenses').doc('e1').set({
        'createdBy': _a,
        'amount': 600,
      });
      await group.collection('expenses').doc('e2').set({
        'createdBy': _b,
        'amount': 400,
      });
      await group.collection('settlements').doc('s1').set({
        'createdBy': _a,
        'amount': 100,
      });
      await db.collection('groupInvites').doc('FLAT22').set({
        'groupId': 'flat',
        'createdBy': _b,
      });

      await eraser.eraseUserData(_a);

      final data = (await group.get()).data()!;
      expect(data['memberUids'], [_b]);
      expect((data['members'] as Map).keys, [_b]);
      expect(data['name'], 'Flat');
      expect(data['ownerUid'], _b);
      expect(await _count(group.collection('expenses')), 2);
      expect(await _count(group.collection('settlements')), 1);
      expect((await db.doc('groupInvites/FLAT22').get()).exists, isTrue);
    },
  );

  test('a group A is not in is untouched', () async {
    final group = db.collection('groups').doc('b-only');
    await group.set({
      'ownerUid': _b,
      'memberUids': [_b],
      'members': {
        _b: {'name': 'B'},
      },
    });
    await group.collection('expenses').doc('e1').set({'amount': 1});

    await eraser.eraseUserData(_a);

    expect((await group.get()).exists, isTrue);
    expect(await _count(group.collection('expenses')), 1);
  });

  test(
    'more than 400 documents are deleted in batches of at most 400',
    () async {
      // 1001 more for A on top of the 3 seeded: 1004 in total.
      for (var i = 0; i < 1001; i++) {
        await db.collection('transactions').doc('bulk-$i').set({'uid': _a});
      }
      db.batchSizes.clear();

      await eraser.eraseUserData(_a);

      expect(
        await _count(db.collection('transactions').where('uid', isEqualTo: _a)),
        0,
      );
      expect(
        await _count(db.collection('transactions').where('uid', isEqualTo: _b)),
        3,
      );
      // fake_cloud_firestore's batch also rejects more than 500 writes, so a
      // single unpaged batch would have thrown.
      expect(
        db.batchSizes.every((n) => n <= 400),
        isTrue,
        reason: '${db.batchSizes}',
      );
      // No groups, so the first batches are the transactions: 400 + 400 + 204.
      expect(db.batchSizes.take(3), [400, 400, 204]);
    },
  );

  test('erasing twice is safe (retry after a partial failure)', () async {
    await eraser.eraseUserData(_a);
    await eraser.eraseUserData(_a);

    expect(
      await _count(db.collection('transactions').where('uid', isEqualTo: _b)),
      3,
    );
  });
}
