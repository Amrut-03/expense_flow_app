import 'dart:async';

import 'package:expense_flow_app/features/ai/domain/services/answer/device_capability.dart';
import 'package:expense_flow_app/features/ai/domain/services/gemma/gemma_manager.dart';

/// DeviceCapability with a fixed RAM figure (null = unknown).
class FakeRam implements DeviceCapability {
  FakeRam(this.mb);
  final int? mb;
  @override
  Future<int?> totalRamMb() async => mb;
}

/// GemmaManager without the native runtime. Counts the calls that would
/// touch the model; [installGate] holds a download open, [installError]
/// makes it fail after reporting progress.
class FakeGemmaManager implements GemmaManager {
  FakeGemmaManager({this.installed = false, this.failInit = false});

  bool installed;
  bool failInit;
  int initCalls = 0;
  int installCalls = 0;

  /// When set, [installDefaultModel] waits for it after the first progress
  /// report, so a test can act while the download is in flight.
  Completer<void>? installGate;

  /// When set, [installDefaultModel] throws it once progress reaches 100
  /// (as a failed integrity check would, after the bytes are downloaded).
  Object? installError;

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
    onProgress?.call(10);
    final gate = installGate;
    if (gate != null) await gate.future;
    for (final p in [50, 100]) {
      onProgress?.call(p);
    }
    final error = installError;
    if (error != null) throw error;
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
