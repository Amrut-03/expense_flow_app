import 'package:expense_flow_app/features/budget/domain/entities/budget_entity.dart';
import 'package:expense_flow_app/features/budget/domain/repositories/budget_repository.dart';
import 'package:expense_flow_app/features/insights/domain/usecases/weekly_digest_usecase.dart';
import 'package:expense_flow_app/features/recurring/domain/entities/recurring_expense_entity.dart';
import 'package:expense_flow_app/features/recurring/domain/repositories/recurring_expense_repository.dart';

import 'expense_factory.dart';
import 'in_memory_expense_repository.dart';

/// Scriptable [DigestWriter] that counts every call the use case makes.
class FakeDigestWriter implements DigestWriter {
  FakeDigestWriter({
    this.loaded = false,
    this.available = true,
    this.output = 'A calm week overall.',
  });

  bool loaded;
  bool available;
  String output;

  int isLoadedCalls = 0;
  int isAvailableCalls = 0;
  int rewriteCalls = 0;

  @override
  bool get isLoaded {
    isLoadedCalls++;
    return loaded;
  }

  @override
  Future<bool> isAvailable() async {
    isAvailableCalls++;
    return available;
  }

  @override
  Future<String> rewrite(List<String> facts) async {
    rewriteCalls++;
    return output;
  }
}

/// In-memory [DigestCache] with the same semantics as the Hive one.
class InMemoryDigestCache implements DigestCache {
  ({String factsKey, List<String> lines, DateTime writtenAt})? entry;
  DateTime? attempt;
  final List<DateTime> markedAttempts = [];

  @override
  ({String factsKey, List<String> lines, DateTime writtenAt})? read() => entry;

  @override
  Future<void> write(
    String factsKey,
    List<String> lines,
    DateTime writtenAt,
  ) async {
    entry = (factsKey: factsKey, lines: lines, writtenAt: writtenAt);
  }

  @override
  DateTime? lastAttemptAt() => attempt;

  @override
  Future<void> markAttempt(DateTime at) async {
    attempt = at;
    markedAttempts.add(at);
  }
}

class EmptyBudgetRepository implements BudgetRepository {
  @override
  Future<Map<String, double>> getLimits() async => const {};
  @override
  Future<Map<String, BudgetPeriod>> getPeriods() async => const {};
  @override
  Future<void> setLimits(Map<String, double> limits) async {}
  @override
  Future<void> setPeriods(Map<String, BudgetPeriod> periods) async {}
  @override
  Future<void> setAll(
    Map<String, double> limits,
    Map<String, BudgetPeriod> periods,
  ) async {}
}

class EmptyRecurringRepository implements RecurringExpenseRepository {
  @override
  Future<List<RecurringExpenseEntity>> getAll() async => const [];
  @override
  Future<RecurringExpenseEntity?> getById(String id) async => null;
  @override
  Future<void> save(RecurringExpenseEntity rule) async {}
  @override
  Future<void> delete(String id) async {}
  @override
  Stream<void> watch() => const Stream.empty();
}

/// A use case over one fixed expense, so the facts stay identical for any
/// clock time on 28 Dec 2026.
GenerateWeeklyDigestUseCase digestUseCase({
  required DateTime Function() now,
  DigestWriter? writer,
  DigestCache? cache,
}) {
  final expenses = InMemoryExpenseRepository();
  final e = expenseOf(
    amount: 450,
    date: DateTime(2026, 12, 27, 13),
    merchant: 'Cafe Mocha',
  );
  expenses.byId[e.id] = e;
  return GenerateWeeklyDigestUseCase(
    expenseRepository: expenses,
    budgetRepository: EmptyBudgetRepository(),
    recurringRepository: EmptyRecurringRepository(),
    writer: writer,
    cache: cache,
    now: now,
  );
}
