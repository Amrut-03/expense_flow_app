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
}
