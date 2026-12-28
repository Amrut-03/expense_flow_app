// HiveLocalAccountDataEraser with real Hive in a temp directory: every user
// box is emptied (or removed from disk when closed), the migration box is
// never touched, and scheduled notifications are cancelled.

import 'dart:io';

import 'package:expense_flow_app/core/storage/hive_boxes.dart';
import 'package:expense_flow_app/core/storage/hive_encryption_key_store.dart';
import 'package:expense_flow_app/core/storage/secure_hive.dart';
import 'package:expense_flow_app/features/auth/data/datasources/local_account_data_eraser.dart';
import 'package:expense_flow_app/features/expense/data/models/expense_model.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

class _MemoryKeyStore extends HiveEncryptionKeyStore {
  List<int>? key;

  @override
  Future<List<int>?> read() async => key;

  @override
  Future<List<int>> create() async => key = Hive.generateSecureKey();
}

class _FakeNotifications extends Fake
    implements FlutterLocalNotificationsPlugin {
  _FakeNotifications({this.fail = false});
  final bool fail;
  int cancelAllCalls = 0;

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    if (fail) throw StateError('plugin not initialised');
  }
}

ExpenseModel _expense(String id) {
  final date = DateTime(2026, 2, 28);
  return ExpenseModel(
    id: id,
    amount: 1499.99,
    currency: 'INR',
    categoryId: 'food',
    title: 'Groceries',
    merchant: 'DMart',
    date: date,
    createdAt: date,
    updatedAt: date,
  );
}

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('local_eraser_test');
    Hive.init(dir.path);
    SecureHive.registerAdapters();
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('covers every HiveBoxes name except hive_meta', () {
    expect(
      HiveLocalAccountDataEraser.userDataBoxes,
      isNot(contains(HiveBoxes.meta)),
    );
    expect(HiveLocalAccountDataEraser.userDataBoxes.toSet(), {
      HiveBoxes.expenses,
      HiveBoxes.budgets,
      HiveBoxes.recurringExpenses,
      HiveBoxes.aiEmbeddings,
      HiveBoxes.aiDisclaimer,
      HiveBoxes.notifications,
      HiveBoxes.notificationState,
      HiveBoxes.notificationSettings,
      HiveBoxes.settings,
      HiveBoxes.exchangeRates,
      HiveBoxes.customCategories,
      HiveBoxes.savingsGoals,
      HiveBoxes.capturedTransactions,
      HiveBoxes.spendingEvents,
    });
  });

  test('after SecureHive startup, every user box is emptied and stays open '
      '(production default box list)', () async {
    // Exactly how the app opens its boxes: encrypted, and typed for
    // expenses, budgets, recurring, embeddings and notifications.
    await Hive.close();
    await SecureHive.initialize(
      keyStore: _MemoryKeyStore(),
      storagePath: dir.path,
    );
    final expenses = Hive.box<ExpenseModel>(HiveBoxes.expenses);
    await expenses.put('e1', _expense('e1'));
    final settings = Hive.box<dynamic>(HiveBoxes.settings);
    await settings.put('currency', 'INR');
    final meta = Hive.box<dynamic>(HiveBoxes.meta);
    final metaBefore = meta.toMap();

    final notifications = _FakeNotifications();
    await HiveLocalAccountDataEraser(notifications: notifications).eraseAll();

    expect(expenses.isOpen, isTrue, reason: 'stays open for the next user');
    expect(expenses.isEmpty, isTrue);
    expect(settings.isEmpty, isTrue);
    expect(meta.toMap(), metaBefore, reason: 'hive_meta is never touched');
    expect(notifications.cancelAllCalls, 1);
  });

  test('clears an open typed, encrypted box', () async {
    final cipher = HiveAesCipher(Hive.generateSecureKey());
    final expenses = await Hive.openBox<ExpenseModel>(
      HiveBoxes.expenses,
      encryptionCipher: cipher,
    );
    await expenses.put('e1', _expense('e1'));
    await expenses.put('e2', _expense('e2'));

    await HiveLocalAccountDataEraser(
      notifications: _FakeNotifications(),
      boxNames: const [HiveBoxes.expenses],
    ).eraseAll();

    expect(expenses.isOpen, isTrue);
    expect(expenses.isEmpty, isTrue);
    await expenses.close();
    final reopened = await Hive.openBox<ExpenseModel>(
      HiveBoxes.expenses,
      encryptionCipher: cipher,
    );
    expect(reopened.isEmpty, isTrue, reason: 'the clear reached the disk');
  });

  test('clears open untyped boxes, deletes closed ones, keeps hive_meta, '
      'cancels notifications', () async {
    final settings = await Hive.openBox<dynamic>(HiveBoxes.settings);
    await settings.put('currency', 'INR');

    // Exists on disk but closed.
    final goals = await Hive.openBox<dynamic>(HiveBoxes.savingsGoals);
    await goals.put('g1', 'Goa trip');
    await goals.close();
    expect(await Hive.boxExists(HiveBoxes.savingsGoals), isTrue);

    final meta = await Hive.openBox<dynamic>(HiveBoxes.meta);
    await meta.put('migrated_v2', true);

    final notifications = _FakeNotifications();
    await HiveLocalAccountDataEraser(
      notifications: notifications,
      boxNames: const [HiveBoxes.settings, HiveBoxes.savingsGoals],
    ).eraseAll();

    expect(settings.isOpen, isTrue);
    expect(settings.isEmpty, isTrue);
    expect(await Hive.boxExists(HiveBoxes.savingsGoals), isFalse);
    expect(meta.get('migrated_v2'), isTrue);
    expect(notifications.cancelAllCalls, 1);
  });

  test('boxes that never existed are skipped without creating them', () async {
    await HiveLocalAccountDataEraser(
      notifications: _FakeNotifications(),
      boxNames: const [HiveBoxes.spendingEvents],
    ).eraseAll();

    expect(Hive.isBoxOpen(HiveBoxes.spendingEvents), isFalse);
    expect(await Hive.boxExists(HiveBoxes.spendingEvents), isFalse);
  });

  test('only the given box names are touched', () async {
    final budgets = await Hive.openBox<dynamic>(HiveBoxes.budgets);
    await budgets.put('food', 5000);
    final rates = await Hive.openBox<dynamic>(HiveBoxes.exchangeRates);
    await rates.put('USD', 83.2);

    await HiveLocalAccountDataEraser(
      notifications: _FakeNotifications(),
      boxNames: const [HiveBoxes.budgets],
    ).eraseAll();

    expect(budgets.isEmpty, isTrue);
    expect(rates.get('USD'), 83.2);
  });

  test('a throwing notifications plugin does not fail the erase', () async {
    final box = await Hive.openBox<dynamic>(HiveBoxes.notifications);
    await box.put('n1', 'Budget 80% used');
    final notifications = _FakeNotifications(fail: true);

    await expectLater(
      HiveLocalAccountDataEraser(
        notifications: notifications,
        boxNames: const [HiveBoxes.notifications],
      ).eraseAll(),
      completes,
    );
    expect(box.isEmpty, isTrue);
    expect(notifications.cancelAllCalls, 1);
  });
}
