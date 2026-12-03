import 'package:expense_flow_app/features/budget/data/datasources/remote/budget_remote_datasource.dart';
import 'package:expense_flow_app/features/budget/data/models/budget_model.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late String? currentUid;
  late BudgetRemoteDataSourceImpl dataSource;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    currentUid = 'alice';
    dataSource = BudgetRemoteDataSourceImpl(
      firestore: firestore,
      getUid: () => currentUid,
    );
  });

  BudgetModel budget(String categoryId, double limit) =>
      BudgetModel(categoryId: categoryId, limit: limit);

  test('stores each budget under a per-user document id', () async {
    await dataSource.pushBudget(budget('bills', 2500));

    final doc = await firestore.doc('budgets/alice_bills').get();
    expect(doc.exists, isTrue);
    expect(doc.data()!['uid'], 'alice');
    expect((await firestore.doc('budgets/bills').get()).exists, isFalse);
  });

  test('two users can budget the same category independently', () async {
    await dataSource.pushBudget(budget('bills', 2500));
    currentUid = 'bob';
    await dataSource.pushBudget(budget('bills', 900));

    final bob = await dataSource.fetchBudgets();
    expect(bob.single.limit, 900);

    currentUid = 'alice';
    final alice = await dataSource.fetchBudgets();
    expect(alice.single.limit, 2500);
  });

  test(
    'moves a legacy budgets/{categoryId} document to the per-user id',
    () async {
      await firestore.doc('budgets/food').set({
        ...budget('food', 3000).toJson(),
        'uid': 'alice',
      });

      final fetched = await dataSource.fetchBudgets();

      expect(fetched.single.categoryId, 'food');
      expect(fetched.single.limit, 3000);
      expect((await firestore.doc('budgets/food').get()).exists, isFalse);
      final migrated = await firestore.doc('budgets/alice_food').get();
      expect(migrated.data()!['limit'], 3000);
    },
  );

  test('prefers the per-user document when a legacy one also exists', () async {
    await firestore.doc('budgets/food').set({
      ...budget('food', 1000).toJson(),
      'uid': 'alice',
    });
    await dataSource.pushBudget(budget('food', 3000));

    final fetched = await dataSource.fetchBudgets();

    expect(fetched.single.limit, 3000);
    expect((await firestore.doc('budgets/food').get()).exists, isFalse);
    expect(
      (await firestore.doc('budgets/alice_food').get()).data()!['limit'],
      3000,
    );
  });

  test('leaves another user\'s legacy document alone', () async {
    await firestore.doc('budgets/bills').set({
      ...budget('bills', 5000).toJson(),
      'uid': 'bob',
    });

    final fetched = await dataSource.fetchBudgets();

    expect(fetched, isEmpty);
    expect((await firestore.doc('budgets/bills').get()).exists, isTrue);
  });

  test('deleteBudget removes the per-user document', () async {
    await dataSource.pushBudget(budget('bills', 2500));

    await dataSource.deleteBudget('bills');

    expect((await firestore.doc('budgets/alice_bills').get()).exists, isFalse);
    expect(await dataSource.fetchBudgets(), isEmpty);
  });

  test('watchBudgets emits only the signed-in user\'s budgets', () async {
    await dataSource.pushBudget(budget('bills', 2500));
    currentUid = 'bob';
    await dataSource.pushBudget(budget('bills', 900));
    currentUid = 'alice';

    final emitted = await dataSource.watchBudgets().first;

    expect(emitted.single.limit, 2500);
  });
}
