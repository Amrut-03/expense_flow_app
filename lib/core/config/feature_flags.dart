/// Compile-time switches for features that ship only when a store review or
/// a product decision allows it. Set with `--dart-define=NAME=true`.
abstract final class FeatureFlags {
  /// Bank/UPI SMS auto-detect.
  ///
  /// Off by default: Google Play rejects READ_SMS until an SMS permissions
  /// declaration is approved for this app, so release builds also strip the
  /// permission (android/app/src/release/AndroidManifest.xml). To bring the
  /// feature back once approved, delete that file and default this to true.
  /// Debug builds keep the permission, so the feature can still be tested
  /// with `--dart-define=SMS_CAPTURE=true`.
  static const bool smsCapture = bool.fromEnvironment('SMS_CAPTURE');

  /// The on-device LLM: written chat answers, voice-entry refinement and the
  /// AI-written weekly digest.
  ///
  /// Off by default: the 0.5B model does its own arithmetic and nothing yet
  /// checks the figures it writes, so production answers chat questions with
  /// facts computed in Dart ("lite mode"), never offers the model download,
  /// and never loads the model. Turn on with
  /// `--dart-define=GENERATIVE_AI=true` for testing.
  static const bool generativeAi = bool.fromEnvironment('GENERATIVE_AI');
}
