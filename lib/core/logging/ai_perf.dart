import 'package:flutter/foundation.dart';

/// Debug-only timing log for the AI pipeline (`adb logcat | grep AI-PERF`).
/// Logs durations and counts only, never prompts or answers.
void aiPerf(String message) {
  if (!kDebugMode) return;
  debugPrint('[AI-PERF] $message');
}
