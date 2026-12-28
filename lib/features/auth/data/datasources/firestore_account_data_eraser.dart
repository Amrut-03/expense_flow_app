import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/services/account_data_eraser.dart';

/// Deletes a user's Firestore data before their account is deleted.
///
/// * `transactions`, `budgets`, `ai_reports`: documents whose `uid` is the
///   user's.
/// * `settings/{uid}`, `users/{uid}/devices`, `users/{uid}/budget_alerts`.
/// * Groups: the user leaves each group, which removes their name. A group
///   they are the last member of is deleted with its expenses, settlements
///   and current invite. Expenses they added to a group others still use are
///   kept, so the other members' balances still add up; they keep only the
///   user's ID, which stops pointing at anyone once the account is deleted.
///
/// Reads come from the server, never the offline cache, so nothing is missed.
class FirestoreAccountDataEraser implements CloudAccountDataEraser {
  FirestoreAccountDataEraser(this._db);

  final FirebaseFirestore _db;

  /// Firestore allows 500 writes per batch.
  static const _batchSize = 400;

  static const _server = GetOptions(source: Source.server);

  @override
  Future<void> eraseUserData(String uid) async {
    await _leaveGroups(uid);

    await _deleteAll(
      _db.collection('transactions').where('uid', isEqualTo: uid),
    );
    await _deleteAll(_db.collection('budgets').where('uid', isEqualTo: uid));
    await _deleteAll(_db.collection('ai_reports').where('uid', isEqualTo: uid));

    final user = _db.collection('users').doc(uid);
    await _deleteAll(user.collection('devices'));
    await _deleteAll(user.collection('budget_alerts'));

    await _db.collection('settings').doc(uid).delete();
  }

  Future<void> _leaveGroups(String uid) async {
    final groups = await _db
        .collection('groups')
        .where('memberUids', arrayContains: uid)
        .get(_server);

    for (final group in groups.docs) {
      final members = List<String>.from(
        group.data()['memberUids'] as List? ?? const [],
      );
      if (members.length <= 1) {
        await _deleteAll(group.reference.collection('expenses'));
        await _deleteAll(group.reference.collection('settlements'));
        final code = group.data()['inviteCode'] as String?;
        if (code != null && code.isNotEmpty) {
          await _db.collection('groupInvites').doc(code).delete();
        }
        await group.reference.delete();
      } else {
        await group.reference.update({
          'memberUids': FieldValue.arrayRemove([uid]),
          'members.$uid': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
  }

  Future<void> _deleteAll(Query<Map<String, dynamic>> query) async {
    while (true) {
      final page = await query.limit(_batchSize).get(_server);
      if (page.docs.isEmpty) return;
      final batch = _db.batch();
      for (final doc in page.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (page.docs.length < _batchSize) return;
    }
  }
}
