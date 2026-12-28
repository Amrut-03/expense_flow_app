/// Contract for managing the on-device Gemma model lifecycle.
///
/// Implementations wrap the `flutter_gemma` plugin and keep the concrete
/// package out of the domain and presentation layers. Callers never build
/// prompts here; they pass a ready-to-use prompt string.
abstract interface class GemmaManager {
  /// Initialises the Gemma runtime and loads the active model into memory
  /// when one is installed, so the first question doesn't pay for it.
  /// Safe to call repeatedly and concurrently.
  Future<void> initialize();

  /// Downloads and installs the model from [url], making it the active model.
  ///
  /// [onProgress], when provided, reports download progress as a percentage.
  Future<void> downloadModel({
    required String url,
    void Function(int progress)? onProgress,
  });

  /// Downloads and installs the app's default model, then loads it.
  ///
  /// Throws [StateError] when no default model URL is configured.
  Future<void> installDefaultModel({void Function(int progress)? onProgress});

  /// Whether a model is installed and active, i.e. [generateResponse] can
  /// run.
  Future<bool> hasActiveModel();

  /// Whether the model is already in memory, so generating would not have to
  /// load it first. Background work (the weekly digest) uses this to avoid
  /// loading ~550 MB just for itself.
  bool get isModelLoaded;

  /// Returns whether the model identified by [modelId] is installed.
  Future<bool> isModelDownloaded({required String modelId});

  /// Streams the model's token-by-token response for [prompt].
  ///
  /// [systemInstruction], when provided, is sent as the model's system
  /// message so the model treats it as authoritative context (for example
  /// "answer only from the data below"). The stream completes when
  /// generation finishes or the output-token cap is reached.
  ///
  /// Never downloads a model: throws [AiModelNotInstalledException] when
  /// none is installed, so callers can fall back instead of blocking on a
  /// large download.
  ///
  /// Calls are serialised: a second call waits until the previous response
  /// stream has finished or been cancelled.
  Future<Stream<String>> generateResponse(
    String prompt, {
    String? systemInstruction,
  });

  /// Releases the loaded model and resets the Gemma runtime.
  Future<void> dispose();
}

/// Thrown by [GemmaManager.generateResponse] when no model is installed yet.
class AiModelNotInstalledException implements Exception {
  const AiModelNotInstalledException();

  @override
  String toString() => 'AiModelNotInstalledException: no AI model installed.';
}
