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
    this.downloadSizeMb = 547,
    Future<bool> Function()? isOnMobileData,
  }) : _isOnMobileData = isOnMobileData ?? _never;

  static Future<bool> _never() async => false;

  /// Size of the default model download, shown before it starts.
  final int downloadSizeMb;

  final Future<bool> Function() _isOnMobileData;

  /// Whether the phone is on mobile data only (no Wi-Fi or Ethernet), so the
  /// user should confirm a large download first. A failed check counts as
  /// not mobile, since the download stays the user's choice either way.
  Future<bool> isOnMobileData() async {
    try {
      return await _isOnMobileData();
    } catch (_) {
      return false;
    }
  }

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
