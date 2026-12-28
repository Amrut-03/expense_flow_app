import 'dart:async';

import 'package:expense_flow_app/features/ai/data/gemma/model_integrity.dart';
import 'package:expense_flow_app/features/ai/domain/usecases/prepare_ai_model_usecase.dart';
import 'package:expense_flow_app/features/ai/presentation/cubit/ai_model_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/ai_model_fakes.dart';

AiModelCubit _cubit(
  FakeGemmaManager gemma, {
  int? ram = 8000,
  Future<bool> Function()? isOnMobileData,
}) => AiModelCubit(
  PrepareAiModelUseCase(
    gemma: gemma,
    device: FakeRam(ram),
    isOnMobileData: isOnMobileData,
  ),
);

Future<bool> _mobile() async => true;
Future<bool> _wifi() async => false;

void main() {
  test('installed model is warmed up once', () async {
    final gemma = FakeGemmaManager(installed: true);
    final c = _cubit(gemma);
    final phases = <AiModelPhase>[];
    final sub = c.stream.listen((s) => phases.add(s.phase));

    await c.prepare();
    await c.prepare();
    await Future<void>.delayed(Duration.zero);

    expect(phases, [AiModelPhase.loading, AiModelPhase.ready]);
    expect(gemma.initCalls, 1);
    await sub.cancel();
    await c.close();
  });

  test('missing model is offered, not downloaded automatically', () async {
    final gemma = FakeGemmaManager();
    final c = _cubit(gemma);

    await c.prepare();

    expect(c.state.phase, AiModelPhase.notInstalled);
    expect(gemma.installCalls, 0);
    await c.close();
  });

  test('download reports progress, then loads the model', () async {
    final gemma = FakeGemmaManager();
    final c = _cubit(gemma);
    final states = <AiModelState>[];
    final sub = c.stream.listen(states.add);

    await c.prepare();
    await c.download();
    await Future<void>.delayed(Duration.zero);

    expect(states.map((s) => (s.phase, s.progress)), [
      (AiModelPhase.notInstalled, 0),
      (AiModelPhase.downloading, 0),
      (AiModelPhase.downloading, 10),
      (AiModelPhase.downloading, 50),
      (AiModelPhase.loading, 0),
      (AiModelPhase.ready, 0),
    ]);
    await sub.cancel();
    await c.close();
  });

  test('low-RAM phones stay lite-only and never touch the model', () async {
    final gemma = FakeGemmaManager(installed: true);
    final c = _cubit(gemma, ram: 2048);

    await c.prepare();

    expect(c.state.phase, AiModelPhase.liteOnly);
    expect(gemma.initCalls, 0);
    await c.close();
  });

  test('a failed warm-up can be retried', () async {
    final gemma = FakeGemmaManager(installed: true, failInit: true);
    final c = _cubit(gemma);

    await c.prepare();
    expect(c.state.phase, AiModelPhase.failed);

    gemma.failInit = false;
    await c.prepare();
    expect(c.state.phase, AiModelPhase.ready);
    await c.close();
  });

  group('download on mobile data', () {
    // Ready to offer the download: prepare() found no model.
    Future<AiModelCubit> offered(
      FakeGemmaManager gemma,
      Future<bool> Function() isOnMobileData,
    ) async {
      final c = _cubit(gemma, isOnMobileData: isOnMobileData);
      await c.prepare();
      expect(c.state.phase, AiModelPhase.notInstalled);
      return c;
    }

    test('asks first and does not start the download', () async {
      final gemma = FakeGemmaManager();
      final c = await offered(gemma, _mobile);

      await c.requestDownload();

      expect(c.state.phase, AiModelPhase.confirmMobileData);
      expect(gemma.installCalls, 0);
      await c.close();
    });

    test('Not now returns to the offer without downloading', () async {
      final gemma = FakeGemmaManager();
      final c = await offered(gemma, _mobile);

      await c.requestDownload();
      c.declineDownload();

      expect(c.state.phase, AiModelPhase.notInstalled);
      expect(gemma.installCalls, 0);
      await c.close();
    });

    test('confirming downloads and loads the model', () async {
      final gemma = FakeGemmaManager();
      final c = await offered(gemma, _mobile);

      await c.requestDownload();
      await c.download();

      expect(gemma.installCalls, 1);
      expect(c.state.phase, AiModelPhase.ready);
      await c.close();
    });

    test('prepare() while asking keeps the question on screen', () async {
      final gemma = FakeGemmaManager();
      final c = await offered(gemma, _mobile);
      await c.requestDownload();

      await c.prepare();

      expect(c.state.phase, AiModelPhase.confirmMobileData);
      expect(gemma.installCalls, 0);
      expect(gemma.initCalls, 0);
      await c.close();
    });

    test('declineDownload() outside the question changes nothing', () async {
      final gemma = FakeGemmaManager(installed: true);
      final c = _cubit(gemma, isOnMobileData: _mobile);
      await c.prepare();
      expect(c.state.phase, AiModelPhase.ready);

      c.declineDownload();

      expect(c.state.phase, AiModelPhase.ready);
      await c.close();
    });

    test('a failed connectivity check does not block the download', () async {
      final gemma = FakeGemmaManager();
      final c = await offered(gemma, () async => throw StateError('no info'));

      await c.requestDownload();

      expect(gemma.installCalls, 1);
      expect(c.state.phase, AiModelPhase.ready);
      await c.close();
    });
  });

  test('on Wi-Fi, Download starts straight away', () async {
    final gemma = FakeGemmaManager();
    final c = _cubit(gemma, isOnMobileData: _wifi);
    final phases = <AiModelPhase>[];
    final sub = c.stream.listen((s) => phases.add(s.phase));
    await c.prepare();

    await c.requestDownload();
    await Future<void>.delayed(Duration.zero);

    expect(gemma.installCalls, 1);
    expect(phases, isNot(contains(AiModelPhase.confirmMobileData)));
    expect(phases.last, AiModelPhase.ready);
    await sub.cancel();
    await c.close();
  });

  test('Download tapped again mid-download is ignored', () async {
    final gemma = FakeGemmaManager()..installGate = Completer<void>();
    var mobileChecks = 0;
    final c = _cubit(
      gemma,
      isOnMobileData: () async {
        mobileChecks++;
        return true;
      },
    );
    await c.prepare();

    final running = c.download();
    await Future<void>.delayed(Duration.zero);
    expect(c.state.phase, AiModelPhase.downloading);

    await c.requestDownload();

    expect(c.state.phase, AiModelPhase.downloading);
    expect(mobileChecks, 0);
    expect(gemma.installCalls, 1);

    gemma.installGate!.complete();
    await running;
    expect(c.state.phase, AiModelPhase.ready);
    await c.close();
  });

  test('a model that fails its integrity check ends in failed', () async {
    final gemma = FakeGemmaManager()
      ..installError = const ModelIntegrityException('mismatch');
    final c = _cubit(gemma, isOnMobileData: _wifi);
    await c.prepare();

    await c.requestDownload();

    expect(c.state.phase, AiModelPhase.failed);
    expect(gemma.isModelLoaded, isFalse);
    expect(gemma.initCalls, 0);
    await c.close();
  });

  test('taps during a slow mobile-data check start no download', () async {
    final gemma = FakeGemmaManager()..installGate = Completer<void>();
    final check = Completer<bool>();
    var checks = 0;
    final c = _cubit(
      gemma,
      isOnMobileData: () {
        checks++;
        return check.future;
      },
    );
    await c.prepare();

    final first = c.requestDownload();
    await Future<void>.delayed(Duration.zero);
    // Second tap on Download, either path, while the check is pending.
    // Not awaited: on a build without the guard this download would wait
    // on installGate, which only opens at the end of the test.
    final second = c.download();
    final third = c.requestDownload();

    check.complete(true);
    await first;
    await Future<void>.delayed(Duration.zero);

    expect(c.state.phase, AiModelPhase.confirmMobileData);
    expect(gemma.installCalls, 0);
    expect(checks, 1);

    gemma.installGate!.complete();
    await second;
    await third;
    await c.close();
  });
}
