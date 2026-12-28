import 'package:expense_flow_app/features/ai/domain/services/answer/device_capability.dart';
import 'package:expense_flow_app/features/ai/domain/services/gemma/gemma_manager.dart';
import 'package:expense_flow_app/features/ai/domain/usecases/prepare_ai_model_usecase.dart';
import 'package:expense_flow_app/features/ai/presentation/cubit/ai_model_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Ram implements DeviceCapability {
  _Ram(this.mb);
  final int? mb;
  @override
  Future<int?> totalRamMb() async => mb;
}

class _FakeGemma implements GemmaManager {
  _FakeGemma({this.installed = false, this.failInit = false});

  bool installed;
  bool failInit;
  int initCalls = 0;
  int installCalls = 0;

  @override
  Future<void> initialize() async {
    initCalls++;
    if (failInit) throw StateError('engine failed');
  }

  @override
  Future<bool> hasActiveModel() async => installed;

  /// Loaded once a successful initialize ran against an installed model.
  @override
  bool get isModelLoaded => installed && initCalls > 0 && !failInit;

  @override
  Future<void> installDefaultModel({
    void Function(int progress)? onProgress,
  }) async {
    installCalls++;
    for (final p in [10, 50, 100]) {
      onProgress?.call(p);
    }
    installed = true;
    await initialize();
  }

  @override
  Future<void> downloadModel({
    required String url,
    void Function(int progress)? onProgress,
  }) async {}

  @override
  Future<bool> isModelDownloaded({required String modelId}) async => installed;

  @override
  Future<Stream<String>> generateResponse(
    String prompt, {
    String? systemInstruction,
  }) async => const Stream.empty();

  @override
  Future<void> dispose() async {}
}

AiModelCubit _cubit(_FakeGemma gemma, {int? ram = 8000}) =>
    AiModelCubit(PrepareAiModelUseCase(gemma: gemma, device: _Ram(ram)));

void main() {
  test('installed model is warmed up once', () async {
    final gemma = _FakeGemma(installed: true);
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
    final gemma = _FakeGemma();
    final c = _cubit(gemma);

    await c.prepare();

    expect(c.state.phase, AiModelPhase.notInstalled);
    expect(gemma.installCalls, 0);
    await c.close();
  });

  test('download reports progress, then loads the model', () async {
    final gemma = _FakeGemma();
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
    final gemma = _FakeGemma(installed: true);
    final c = _cubit(gemma, ram: 2048);

    await c.prepare();

    expect(c.state.phase, AiModelPhase.liteOnly);
    expect(gemma.initCalls, 0);
    await c.close();
  });

  test('a failed warm-up can be retried', () async {
    final gemma = _FakeGemma(installed: true, failInit: true);
    final c = _cubit(gemma);

    await c.prepare();
    expect(c.state.phase, AiModelPhase.failed);

    gemma.failInit = false;
    await c.prepare();
    expect(c.state.phase, AiModelPhase.ready);
    await c.close();
  });
}
