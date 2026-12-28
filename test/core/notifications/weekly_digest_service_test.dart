import 'package:expense_flow_app/core/notifications/notification_scheduler.dart';
import 'package:expense_flow_app/core/notifications/weekly_digest_service.dart';
import 'package:expense_flow_app/features/insights/domain/usecases/weekly_digest_usecase.dart';
import 'package:expense_flow_app/features/notifications/domain/entities/app_notification.dart';
import 'package:expense_flow_app/features/notifications/domain/repositories/notification_repository.dart';
import 'package:expense_flow_app/features/notifications/domain/usecases/save_notification_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/in_memory_expense_repository.dart';
import '../../helpers/weekly_digest_fakes.dart';

/// Records the flags refresh() passes instead of building a real digest.
class _SpyGenerate extends GenerateWeeklyDigestUseCase {
  _SpyGenerate()
    : super(
        expenseRepository: InMemoryExpenseRepository(),
        budgetRepository: EmptyBudgetRepository(),
        recurringRepository: EmptyRecurringRepository(),
      );

  final calls = <({bool allowModel, bool loadModel})>[];

  @override
  Future<WeeklyDigest> call({
    bool allowModel = true,
    bool loadModel = true,
  }) async {
    calls.add((allowModel: allowModel, loadModel: loadModel));
    return const WeeklyDigest(lines: ['a', 'b'], aiWritten: false);
  }
}

class _MockScheduler extends Mock implements NotificationScheduler {}

class _MockBox extends Mock implements Box<dynamic> {}

class _Inbox implements NotificationRepository {
  final saved = <AppNotification>[];
  @override
  Future<void> save(AppNotification notification) async =>
      saved.add(notification);
  @override
  Future<void> markRead(String id) async {}
  @override
  Future<void> markAllRead() async {}
  @override
  Future<List<AppNotification>> getAll() async => saved;
  @override
  Future<void> clear() async {}
  @override
  Stream<List<AppNotification>> watch() => const Stream.empty();
}

void main() {
  test('refresh never lets the digest load the model on launch', () async {
    final generate = _SpyGenerate();
    final scheduler = _MockScheduler();
    when(
      () => scheduler.scheduleWeeklySummary(digest: any(named: 'digest')),
    ).thenAnswer((_) async {});
    final box = _MockBox();
    when(() => box.get(any())).thenReturn(null);
    when(() => box.put(any(), any())).thenAnswer((_) async {});
    final inbox = _Inbox();

    await WeeklyDigestService(
      generate: generate,
      scheduler: scheduler,
      saveNotification: SaveNotificationUseCase(inbox),
      stateBox: box,
      now: () => DateTime(2026, 12, 28, 9),
    ).refresh();

    expect(generate.calls, [(allowModel: true, loadModel: false)]);
    verify(
      () => scheduler.scheduleWeeklySummary(digest: any(named: 'digest')),
    ).called(1);
    expect(inbox.saved, hasLength(1));
  });
}
