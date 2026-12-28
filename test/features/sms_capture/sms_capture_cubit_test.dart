import 'dart:async';

import 'package:expense_flow_app/features/sms_capture/domain/entities/captured_transaction.dart';
import 'package:expense_flow_app/features/sms_capture/domain/repositories/sms_capture_repository.dart';
import 'package:expense_flow_app/features/sms_capture/domain/usecases/sms_capture_usecases.dart';
import 'package:expense_flow_app/features/sms_capture/presentation/cubit/sms_capture_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/in_memory_expense_repository.dart';

class _FakeInbox implements SmsInbox {
  _FakeInbox({required this.supported});

  final bool supported;
  int permissionRequests = 0;

  @override
  bool get isSupported => supported;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<List<RawSms>> readSince(DateTime since, {int limit = 500}) async =>
      const [];
}

class _MemoryCaptureRepo implements SmsCaptureRepository {
  _MemoryCaptureRepo({this.enabled = false});

  final Map<String, CapturedTransaction> items = {};
  final StreamController<void> changes = StreamController<void>.broadcast();
  bool enabled;
  DateTime? scannedAt;

  void put(CapturedTransaction c) {
    items[c.id] = c;
    changes.add(null);
  }

  @override
  bool contains(String id) => items.containsKey(id);
  @override
  List<CapturedTransaction> getAll() => items.values.toList();
  @override
  bool isEnabled() => enabled;
  @override
  DateTime? lastScan() => scannedAt;
  @override
  Future<void> save(CapturedTransaction item) async => put(item);
  @override
  Future<void> saveAll(Iterable<CapturedTransaction> list) async {
    for (final i in list) {
      items[i.id] = i;
    }
    changes.add(null);
  }

  @override
  Future<void> setEnabled(bool value) async => enabled = value;
  @override
  Future<void> setLastScan(DateTime time) async => scannedAt = time;
  @override
  Stream<void> watch() => changes.stream;
}

/// Counts invocations instead of reading the inbox.
class _CountingScan extends ScanSmsForTransactionsUseCase {
  _CountingScan({required super.inbox, required super.repository})
    : super(expenseRepository: InMemoryExpenseRepository());

  int calls = 0;

  @override
  Future<int> call() async {
    calls++;
    return 0;
  }
}

CapturedTransaction capture(String id, {int day = 10}) => CapturedTransaction(
  id: id,
  smsId: id,
  sender: 'AD-HDFCBK',
  body: 'Rs 250.00 debited',
  amount: 250,
  merchant: 'Swiggy',
  paymentMethod: 'UPI',
  date: DateTime(2026, 12, day, 12),
);

class _Harness {
  _Harness({required bool supported, bool enabled = false})
    : inbox = _FakeInbox(supported: supported),
      repo = _MemoryCaptureRepo(enabled: enabled);

  final _FakeInbox inbox;
  final _MemoryCaptureRepo repo;
  late final _CountingScan scan = _CountingScan(inbox: inbox, repository: repo);

  SmsCaptureCubit build() => SmsCaptureCubit(
    inbox: inbox,
    repository: repo,
    scan: scan,
    setEnabled: SetSmsCaptureEnabledUseCase(inbox: inbox, repository: repo),
    getPending: GetPendingCapturesUseCase(repo),
    resolve: ResolveCaptureUseCase(repo),
  );
}

/// Drives the binding through a full background -> foreground cycle so an
/// [AppLifecycleListener] sees a real `onResume`.
void backgroundThenResume() {
  final binding = WidgetsBinding.instance;
  for (final s in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    binding.handleAppLifecycleStateChanged(s);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    WidgetsBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  group('SmsCaptureCubit when SMS capture is unavailable', () {
    // Simulates a user upgrading from a build that had SMS capture on: the
    // stored setting is still true and unreviewed captures are still saved.
    late _Harness h;
    late SmsCaptureCubit cubit;

    setUp(() {
      h = _Harness(supported: false, enabled: true);
      h.repo.items['sms_1'] = capture('sms_1');
      h.repo.items['sms_2'] = capture('sms_2', day: 11);
      cubit = h.build();
    });

    tearDown(() => cubit.close());

    test('ignores the stale enabled flag and leftover captures', () {
      expect(cubit.state.supported, isFalse);
      expect(cubit.state.enabled, isFalse);
      expect(cubit.state.pending, isEmpty);
      // The stored data is left alone, so it returns if the feature does.
      expect(h.repo.enabled, isTrue);
      expect(h.repo.items, hasLength(2));
    });

    test('scanNow never runs the scan use case', () async {
      await cubit.scanNow();
      await cubit.scanNow();
      expect(h.scan.calls, 0);
      expect(cubit.state.scanning, isFalse);
    });

    test('does not subscribe to repository changes', () async {
      expect(h.repo.changes.hasListener, isFalse);

      final emitted = <SmsCaptureState>[];
      final sub = cubit.stream.listen(emitted.add);
      h.repo.put(capture('sms_3', day: 12));
      await pumpEventQueue();
      await sub.cancel();

      expect(emitted, isEmpty);
      expect(cubit.state.pending, isEmpty);
    });

    test('returning to the foreground does not trigger a scan', () async {
      backgroundThenResume();
      await pumpEventQueue();
      expect(h.scan.calls, 0);
    });

    test('toggle(true) reports unsupported and stays disabled', () async {
      final result = await cubit.toggle(true);
      await pumpEventQueue();

      expect(result, SmsCaptureToggleResult.unsupported);
      expect(cubit.state.enabled, isFalse);
      expect(h.inbox.permissionRequests, 0);
      expect(h.scan.calls, 0);
    });

    test('toggle(false) clears the stale setting and stays disabled', () async {
      final result = await cubit.toggle(false);

      expect(result, SmsCaptureToggleResult.disabled);
      expect(cubit.state.enabled, isFalse);
      expect(h.repo.enabled, isFalse);
      expect(h.scan.calls, 0);
    });
  });

  group('SmsCaptureCubit when SMS capture is available', () {
    test('reflects the stored setting and loads pending captures', () async {
      final h = _Harness(supported: true, enabled: true);
      h.repo.items['old'] = capture('old', day: 9);
      h.repo.items['new'] = capture('new', day: 12);
      h.repo.items['done'] = capture(
        'done',
        day: 11,
      ).withStatus(CaptureStatus.accepted);
      final cubit = h.build();
      addTearDown(cubit.close);

      expect(cubit.state.supported, isTrue);
      expect(cubit.state.enabled, isTrue);
      // Newest first, reviewed ones excluded.
      expect(cubit.state.pending.map((c) => c.id), ['new', 'old']);
    });

    test('stays disabled when the stored setting is off', () async {
      final h = _Harness(supported: true, enabled: false);
      final cubit = h.build();
      addTearDown(cubit.close);

      expect(cubit.state.enabled, isFalse);
      await cubit.scanNow();
      expect(h.scan.calls, 0);
    });

    test('scanNow runs the scan use case', () async {
      final h = _Harness(supported: true, enabled: true);
      final cubit = h.build();
      addTearDown(cubit.close);

      await cubit.scanNow();
      expect(h.scan.calls, 1);
      expect(cubit.state.scanning, isFalse);
    });

    test('repository changes refresh pending', () async {
      final h = _Harness(supported: true, enabled: true);
      final cubit = h.build();
      addTearDown(cubit.close);
      expect(h.repo.changes.hasListener, isTrue);
      expect(cubit.state.pending, isEmpty);

      h.repo.put(capture('sms_9'));
      await pumpEventQueue();

      expect(cubit.state.pending.map((c) => c.id), ['sms_9']);
    });

    test('returning to the foreground triggers a scan', () async {
      final h = _Harness(supported: true, enabled: true);
      final cubit = h.build();
      addTearDown(cubit.close);

      backgroundThenResume();
      await pumpEventQueue();
      expect(h.scan.calls, 1);
    });

    test('toggle(true) enables and scans straight away', () async {
      final h = _Harness(supported: true, enabled: false);
      final cubit = h.build();
      addTearDown(cubit.close);

      final result = await cubit.toggle(true);

      expect(result, SmsCaptureToggleResult.enabled);
      expect(cubit.state.enabled, isTrue);
      expect(h.repo.enabled, isTrue);
      expect(h.scan.calls, 1);
    });

    test('close stops listening to the repository', () async {
      final h = _Harness(supported: true, enabled: true);
      final cubit = h.build();
      await cubit.close();
      expect(h.repo.changes.hasListener, isFalse);
    });
  });
}
