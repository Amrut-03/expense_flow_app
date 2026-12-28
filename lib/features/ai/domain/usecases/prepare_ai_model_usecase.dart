import '../services/answer/answer_strategy.dart';
import '../services/answer/device_capability.dart';
import '../services/gemma/gemma_manager.dart';

/// Whether the on-device chat model can be used on this phone.
enum AiModelAvailability {
  /// Too little RAM: the chat always answers in lite mode, so the model is
  /// never offered for download.
  liteOnly,

  /// Supported, but the model hasn't been downloaded yet.
  notInstalled,

  /// Installed; [PrepareAiModelUseCase.warmUp] loads it into memory.
  installed,
}

/// Gets the on-device chat model ready before the first question, so the
/// question doesn't pay for runtime start-up, model loading or (worst case)
/// a silent ~550 MB download.
class PrepareAiModelUseCase {
  PrepareAiModelUseCase({
    required this.gemma,
    required this.device,
    this.minRamMb = AdaptiveAnswerStrategy.defaultMinRamMb,
  });

  final GemmaManager gemma;
  final DeviceCapability device;

  /// Same threshold the chat uses to choose lite mode.
  final int minRamMb;

  Future<AiModelAvailability> availability() async {
    final ram = await device.totalRamMb();
    if (ram != null && ram < minRamMb) return AiModelAvailability.liteOnly;
    return await gemma.hasActiveModel()
        ? AiModelAvailability.installed
        : AiModelAvailability.notInstalled;
  }

  /// Starts the runtime and loads the installed model into memory.
  Future<void> warmUp() => gemma.initialize();

  /// Downloads and loads the default model. [onProgress] gets 0–100.
  Future<void> download({void Function(int progress)? onProgress}) =>
      gemma.installDefaultModel(onProgress: onProgress);
}
