import 'package:flutter_gemma/flutter_gemma.dart';

/// Identity of the Gemma model the manager downloads and runs.
class GemmaModelConfig {
  /// Architecture of the model (chat instruct variant).
  final ModelType modelType;

  /// Format of the model file (for example `.task`).
  final ModelFileType fileType;

  /// The model's context window: input (system instruction + prompt) AND the
  /// generated output share this many tokens. It is NOT the response length.
  ///
  /// Must not exceed the KV-cache size baked into the model file (the
  /// `ekvNNNN` suffix of `.task` names); prompts are budgeted so roughly
  /// [maxOutputTokens] remain free for the answer.
  final int maxTokens;

  /// Hard cap on generated tokens per response. MediaPipe `.task` sessions
  /// ignore a native output cap, so [GemmaManagerImpl] stops generation
  /// itself once this many tokens have streamed.
  final int maxOutputTokens;

  /// Wrap prompts in Qwen's ChatML turn markers (`<|im_start|>` …) here.
  ///
  /// flutter_gemma sends `.task` prompts raw, trusting the file to carry a
  /// chat template. The litert-community Qwen2.5 `.task` doesn't: without
  /// the markers the model never ends its turn and streams literal `\n`
  /// until the token cap. When set, the system instruction is folded into
  /// the ChatML system turn instead of flutter_gemma's `[System: …]` prefix.
  final bool applyChatMlTemplate;

  /// Model URL installed by [GemmaManager.installDefaultModel].
  final String? defaultModelUrl;

  /// Expected SHA-256 (lowercase hex) of the file at [defaultModelUrl].
  /// When set with [defaultModelSizeBytes], a downloaded default model that
  /// doesn't match is deleted instead of being loaded.
  final String? defaultModelSha256;

  /// Expected size in bytes of the file at [defaultModelUrl].
  final int? defaultModelSizeBytes;

  /// HuggingFace token for [defaultModelUrl] when it points to a gated model.
  ///
  /// Only needed for gated repos. Never commit a real token.
  final String? huggingFaceToken;

  const GemmaModelConfig({
    this.modelType = ModelType.gemmaIt,
    this.fileType = ModelFileType.task,
    this.maxTokens = 1024,
    this.maxOutputTokens = 256,
    this.applyChatMlTemplate = false,
    this.defaultModelUrl,
    this.defaultModelSha256,
    this.defaultModelSizeBytes,
    this.huggingFaceToken,
  }) : assert(maxOutputTokens > 0 && maxOutputTokens < maxTokens);
}
