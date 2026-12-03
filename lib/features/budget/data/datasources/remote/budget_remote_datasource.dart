import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/budget_model.dart';

abstract class BudgetRemoteDataSource {
  Future<void> pushBudget(BudgetModel budget);
  Future<List<BudgetModel>> fetchBudgets();
  Future<void> deleteBudget(String categoryId);
  Stream<List<BudgetModel>> watchBudgets();
}

/// Budgets live in the top-level `budgets` collection, one document per user
/// and category, with the id `{uid}_{categoryId}`.
///
/// Older versions used the bare category id (`budgets/bills`), which every
/// user shared: the first user to save a category owned that document and the
/// security rules then rejected everyone else's writes. Documents still at a
/// legacy id are moved to the per-user id the next time their owner fetches.
class BudgetRemoteDataSourceImpl implements BudgetRemoteDataSource {
  final FirebaseFirestore firestore;
  final String? Function() getUid;

  BudgetRemoteDataSourceImpl({required this.firestore, required this.getUid});

  static const String _collection = 'budgets';

  CollectionReference<Map<String, dynamic>> get _budgets =>
      firestore.collection(_collection);

  static String docIdFor(String uid, String categoryId) => '${uid}_$categoryId';

  String _requireUid() {
    final uid = getUid();
    if (uid == null || uid.isEmpty) {
      throw Exception('No signed-in user to access remote data');
    }
    return uid;
  }

  @override
  Future<void> pushBudget(BudgetModel budget) async {
    final uid = _requireUid();
    final data = budget.toJson()
      ..['uid'] = uid
      ..['syncStatus'] = 'synced'
      ..['lastSyncedAt'] = DateTime.now().toIso8601String();
    await _budgets
        .doc(docIdFor(uid, budget.categoryId))
        .set(data, SetOptions(merge: true));
  }

  @override
  Future<List<BudgetModel>> fetchBudgets() async {
    final uid = _requireUid();
    final snapshot = await _budgets.where('uid', isEqualTo: uid).get();
    await _migrateLegacyDocs(uid, snapshot.docs);
    return _toModels(uid, snapshot.docs);
  }

  @override
  Future<void> deleteBudget(String categoryId) async {
    final uid = _requireUid();
    await _budgets.doc(docIdFor(uid, categoryId)).delete();
    await _deleteLegacyIfOwned(categoryId);
  }

  @override
  Stream<List<BudgetModel>> watchBudgets() {
    final uid = getUid();
    if (uid == null || uid.isEmpty) {
      return const Stream.empty();
    }
    return _budgets
        .where('uid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) => _toModels(uid, snapshot.docs));
  }

  /// One model per category. When a category has both a per-user document and
  /// a legacy one, the per-user document wins.
  List<BudgetModel> _toModels(
    String uid,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final byCategory = <String, BudgetModel>{};
    final fromCurrentId = <String>{};
    for (final doc in docs) {
      final model = BudgetModel.fromJson(Map<String, dynamic>.from(doc.data()));
      final isCurrent = doc.id == docIdFor(uid, model.categoryId);
      if (isCurrent || !fromCurrentId.contains(model.categoryId)) {
        byCategory[model.categoryId] = model;
        if (isCurrent) fromCurrentId.add(model.categoryId);
      }
    }
    return byCategory.values.toList();
  }

  Future<void> _migrateLegacyDocs(
    String uid,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    final currentIds = docs.map((d) => d.id).toSet();
    for (final doc in docs) {
      final categoryId = doc.data()['categoryId'] as String?;
      if (categoryId == null || doc.id != categoryId) continue;
      final newId = docIdFor(uid, categoryId);
      final batch = firestore.batch();
      if (!currentIds.contains(newId)) {
        batch.set(_budgets.doc(newId), doc.data());
      }
      batch.delete(doc.reference);
      await batch.commit();
    }
  }

  /// A legacy `budgets/{categoryId}` document may belong to this user or to
  /// someone else; the rules only let its owner delete it.
  Future<void> _deleteLegacyIfOwned(String categoryId) async {
    try {
      await _budgets.doc(categoryId).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
    }
  }
}
