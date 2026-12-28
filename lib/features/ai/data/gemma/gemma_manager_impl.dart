import 'package:expense_flow_app/core/logging/ai_perf.dart';
import 'dart:async';

import 'package:flutter_gemma/flutter_gemma.dart';

import 'model_integrity.dart';
import 'package:flutter_gemma_mediapipe/flutter_gemma_mediapipe.dart';
import '../../domain/services/gemma/gemma_manager.dart';
import 'gemma_model_config.dart';

/// `flutter_gemma`-backed implementation of [GemmaManager].
///
/// The core `flutter_gemma` package registers no inference engine on its own;
/// the MediaPipe engine (for `.task` models) is passed to
/// `FlutterGemma.initialize(...)` here.
///
/// Every [generateResponse] call runs in its own native session: callers send
/// a fully self-contained prompt (context and history included), so each
/// answer must start from a clean KV cache. Generation stops when the answer
/// finishes, is cancelled, or hits [GemmaModelConfig.maxOutputTokens]; the
/// session itself is closed later, when the next one opens (see
/// [_closeGrace] for why it can't be closed straight away).
/// Raw sessions are used rather than `InferenceChat`, which adds history
/// bookkeeping (and native `sizeInTokens` round-trips) the app never uses.
class GemmaManagerImpl implements GemmaManager {
  GemmaManagerImpl({required this.config});

  final GemmaModelConfig config;

  /// Completes once `FlutterGemma.initialize` has run. Memoised so concurrent
  /// callers (chat warm-up and a question) don't initialise twice.
  Future<void>? _runtimeReady;

  /// The loaded model. Memoised for the same reason as [_runtimeReady].
  Future<InferenceModel>? _model;

  /// True once [_model] has finished loading, until it is released.
  bool _modelLoaded = false;

  /// [_model] is cleared by a release, so a load that finishes after being
  /// released doesn't count as loaded.
  @override
  bool get isModelLoaded => _modelLoaded && _model != null;

  /// The session of the latest answer. Kept open after the answer ends and
  /// closed only when the next session is opened (or on [dispose]).
  InferenceModelSession? _session;

  /// When [_session] stopped generating.
  DateTime? _sessionEndedAt;

  /// How long after generation ends a session must stay open before it is
  /// closed. MediaPipe's worker thread can still deliver its final callback
  /// shortly after the Dart stream ends; closing the session frees the Java
  /// listener that callback targets, and the JNI call then aborts the whole
  /// process ("invalid global reference" in LlmInferenceSession.close).
  static const _closeGrace = Duration(milliseconds: 750);

  /// Completes when the in-flight generation (if any) has finished. The
  /// on-device engine runs one session at a time, so the chat, the weekly
  /// digest and the voice refiner must not generate concurrently.
  Future<void> _generationLock = Future.value();

  @override
  Future<void> initialize() async {
    await _ensureRuntime();
    if (FlutterGemma.hasActiveModel()) {
      await _getActiveModel();
    }
  }

  @override
  Future<void> downloadModel({
    required String url,
    void Function(int progress)? onProgress,
  }) async {
    await _ensureRuntime();

    final builder = FlutterGemma.installModel(
      modelType: config.modelType,
      fileType: config.fileType,
    ).fromNetwork(url);

    if (onProgress != null) {
      builder.withProgress(onProgress);
    }

    await builder.install();

    // A model loaded before this install is no longer the active one.
    await _releaseModel();

    if (url == config.defaultModelUrl) await _verifyDefaultModel(force: true);
  }

  /// Checks the default model against its pinned size and SHA-256, so a
  /// changed or corrupted upstream file is never loaded into the native
  /// runtime. Runs after a download ([force]: always hashes) and before every
  /// load (hashes once, then trusts a marker while the size matches), which
  /// also covers a check interrupted by the app being killed and models
  /// installed by earlier builds. A mismatch removes the file and throws.
  Future<void> _verifyDefaultModel({bool force = false}) async {
    final url = config.defaultModelUrl;
    final sha = config.defaultModelSha256;
    final size = config.defaultModelSizeBytes;
    if (url == null || sha == null || size == null) return;

    final fileName = Uri.parse(url).pathSegments.last;
    final path = await FlutterGemma.getModelPath(fileName);
    final sw = Stopwatch()..start();
    final ok = await verifyModelFileOnce(
      path,
      sizeBytes: size,
      sha256Hex: sha,
      force: force,
    );
    aiPerf('gemma model verify ${sw.elapsedMilliseconds}ms (ok=$ok)');
    if (ok) return;

    try {
      await FlutterGemma.uninstallModel(fileName);
    } catch (_) {
      // Already gone or never registered; the identity is cleared below.
    }
    try {
      await FlutterGemma.clearActiveInferenceIdentity();
    } catch (_) {}
    throw const ModelIntegrityException(
      'The downloaded AI model did not match the expected file.',
    );
  }

  @override
  Future<void> installDefaultModel({
    void Function(int progress)? onProgress,
  }) async {
    final url = config.defaultModelUrl;
    if (url == null) {
      throw StateError('No default model URL is configured.');
    }
    await downloadModel(url: url, onProgress: onProgress);
    await initialize();
  }

  @override
  Future<bool> hasActiveModel() async {
    await _ensureRuntime();
    return FlutterGemma.hasActiveModel();
  }

  @override
  Future<bool> isModelDownloaded({required String modelId}) async {
    await _ensureRuntime();
    return FlutterGemma.isModelInstalled(modelId);
  }

  @override
  Future<Stream<String>> generateResponse(
    String prompt, {
    String? systemInstruction,
  }) async {
    final previous = _generationLock;
    final done = Completer<void>();
    _generationLock = done.future;
    void release() {
      if (!done.isCompleted) done.complete();
    }

    final sw = Stopwatch()..start();
    await previous;
    aiPerf('gemma lock wait ${sw.elapsedMilliseconds}ms');
    InferenceModelSession? session;
    try {
      sw.reset();
      final chatMl = config.applyChatMlTemplate;
      if (chatMl) prompt = chatMlPrompt(prompt, systemInstruction);
      session = await _openSession(chatMl ? null : systemInstruction);
      aiPerf('gemma openSession ${sw.elapsedMilliseconds}ms');
      sw.reset();
      await session.addQueryChunk(Message.text(text: prompt, isUser: true));
      aiPerf(
        'gemma addQueryChunk ${sw.elapsedMilliseconds}ms, prompt ${prompt.length} chars + system ${systemInstruction?.length ?? 0} chars',
      );
      return _streamCapped(session, release);
    } catch (_) {
      if (session != null) await _closeSession(session);
      release();
      rethrow;
    }
  }

  /// Formats one user turn (plus system turn) in Qwen's ChatML, ending with
  /// an open assistant turn for the model to complete.
  static String chatMlPrompt(String prompt, String? systemInstruction) {
    final system = systemInstruction?.trim();
    return '${system == null || system.isEmpty ? '' : '<|im_start|>system\n$system<|im_end|>\n'}'
        '<|im_start|>user\n$prompt<|im_end|>\n'
        '<|im_start|>assistant\n';
  }

  Future<InferenceModelSession> _openSession(String? systemInstruction) async {
    await _ensureRuntime();
    if (!FlutterGemma.hasActiveModel()) {
      throw const AiModelNotInstalledException();
    }

    final model = await _getActiveModel();
    final stale = _session;
    if (stale != null) await _closeSessionSafely(stale);

    final session = await model.createSession(
      systemInstruction: systemInstruction,
    );
    _session = session;
    _sessionEndedAt = null;
    return session;
  }

  /// Relays [session]'s tokens, stopping generation once
  /// [GemmaModelConfig.maxOutputTokens] chunks have streamed (MediaPipe has
  /// no native output cap). The session is closed and the generation lock
  /// released when the stream ends, errors, hits the cap, or is cancelled.
  Stream<String> _streamCapped(
    InferenceModelSession session,
    void Function() release,
  ) {
    late final StreamController<String> controller;
    StreamSubscription<String>? sub;
    var emitted = 0;
    var finished = false;
    final sw = Stopwatch();

    /// [completed] is true when the engine ended the answer itself; any
    /// other end (cap, cancel, error) stops native generation first. The
    /// session is NOT closed here: see [_closeGrace].
    Future<void> finish({bool completed = false}) async {
      if (finished) return;
      finished = true;
      aiPerf(
        'gemma done ${sw.elapsedMilliseconds}ms, $emitted chunks'
        '${emitted >= config.maxOutputTokens ? ' (CAPPED)' : ''}',
      );
      await sub?.cancel();
      if (!completed) {
        try {
          await session.stopGeneration();
        } catch (_) {
          // Already finished, or stop unsupported; nothing to stop.
        }
      }
      _sessionEndedAt = DateTime.now();
      release();
      if (!controller.isClosed) await controller.close();
    }

    controller = StreamController<String>(
      onListen: () {
        sw.start();
        sub = session.getResponseAsync().listen(
          (token) {
            if (finished || token.isEmpty) return;
            if (emitted == 0) {
              aiPerf('gemma first token ${sw.elapsedMilliseconds}ms');
            }
            controller.add(token);
            if (++emitted >= config.maxOutputTokens) unawaited(finish());
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!controller.isClosed) controller.addError(error, stackTrace);
            unawaited(finish());
          },
          onDone: () => unawaited(finish(completed: true)),
        );
      },
      onCancel: finish,
    );
    return controller.stream;
  }

  /// Closes [session] once it has been idle for [_closeGrace].
  Future<void> _closeSessionSafely(InferenceModelSession session) async {
    final endedAt = _sessionEndedAt;
    if (endedAt != null) {
      final wait = _closeGrace - DateTime.now().difference(endedAt);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
    }
    await _closeSession(session);
  }

  /// Closes [session] immediately. Only safe when it never started
  /// generating; otherwise use [_closeSessionSafely].
  Future<void> _closeSession(InferenceModelSession session) async {
    if (identical(_session, session)) _session = null;
    try {
      await session.close();
    } catch (_) {
      // Already closed or superseded; nothing left to release.
    }
  }

  @override
  Future<void> dispose() async {
    final session = _session;
    if (session != null) await _closeSessionSafely(session);
    await _releaseModel();
    await FlutterGemma.dispose();
    _runtimeReady = null;
  }

  Future<void> _ensureRuntime() => _runtimeReady ??= _initRuntime();

  Future<void> _initRuntime() async {
    try {
      await FlutterGemma.initialize(
        inferenceEngines: [MediaPipeEngine()],
        huggingFaceToken: config.huggingFaceToken,
      );
    } catch (_) {
      _runtimeReady = null;
      rethrow;
    }
  }

  Future<InferenceModel> _getActiveModel() => _model ??= _loadModel();

  Future<InferenceModel> _loadModel() async {
    try {
      await _verifyDefaultModel();
      final sw = Stopwatch()..start();
      final m = await FlutterGemma.getActiveModel(maxTokens: config.maxTokens);
      aiPerf('gemma model load ${sw.elapsedMilliseconds}ms');
      _modelLoaded = true;
      return m;
    } catch (_) {
      _model = null;
      _modelLoaded = false;
      rethrow;
    }
  }

  Future<void> _releaseModel() async {
    final pending = _model;
    _model = null;
    _modelLoaded = false;
    if (pending == null) return;
    try {
      await (await pending).close();
    } catch (_) {
      // Failed to load or already closed.
    }
  }
}
