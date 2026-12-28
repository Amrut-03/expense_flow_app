// Text checks of the release build files: android/app/build.gradle.kts,
// android/app/proguard-rules.pro and the Play Store deploy workflow.
//
// These read the files as plain text. They do not run Gradle, R8 or GitHub
// Actions, so they only prove what the files say: that the release settings
// Play needs are still written down, not that a build with them succeeds.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _gradlePath = 'android/app/build.gradle.kts';
const _proguardPath = 'android/app/proguard-rules.pro';
const _workflowPath = '.github/workflows/deploy-to-play-store.yml';

/// Play's current minimum target API level for new apps and updates.
const _minTargetSdk = 36;

String _read(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path is missing');
  return file.readAsStringSync();
}

/// Removes `//` line comments and `/* */` block comments from Kotlin source,
/// so a commented-out setting does not count. Good enough for this file: it
/// has no string literals that contain `//`.
String _stripKotlinComments(String source) => source
    .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
    .replaceAll(RegExp(r'//[^\n]*'), '');

/// Lines that are not blank and not `#` comments (ProGuard and YAML).
List<String> _activeHashCommentLines(String source) => source
    .split('\n')
    .map((l) => l.replaceFirst(RegExp(r'\s+#.*$'), ''))
    .where((l) => l.trim().isNotEmpty && !l.trimLeft().startsWith('#'))
    .toList();

/// The body of the first `<header> { ... }` block in [source], matched by
/// brace depth, or null when [header] is not followed by a block.
String? _block(String source, Pattern header) {
  final match = header.allMatches(source).firstOrNull;
  if (match == null) return null;
  final open = source.indexOf('{', match.end - 1);
  if (open < 0) return null;
  var depth = 0;
  for (var i = open; i < source.length; i++) {
    final c = source[i];
    if (c == '{') depth++;
    if (c == '}') {
      depth--;
      if (depth == 0) return source.substring(open + 1, i);
    }
  }
  return null;
}

class _Step {
  _Step(this.text)
      : name = RegExp(r'^\s*-?\s*name:\s*(.+?)\s*$', multiLine: true)
                .firstMatch(text)
                ?.group(1) ??
            '';

  final String text;
  final String name;
}

/// The steps of the workflow's single job, in order. Each step starts with
/// `- ` at the indentation of the first item under `steps:`.
List<_Step> _workflowSteps(String workflow) {
  final lines = _activeHashCommentLines(workflow);
  final stepsAt = lines.indexWhere((l) => l.trim() == 'steps:');
  expect(stepsAt, greaterThanOrEqualTo(0), reason: 'workflow has no steps:');
  final body = lines.sublist(stepsAt + 1);
  final itemIndent = RegExp(r'^(\s*)- ').firstMatch(body.first)!.group(1)!;
  final steps = <List<String>>[];
  for (final line in body) {
    if (line.startsWith('$itemIndent- ')) {
      steps.add([line]);
    } else if (steps.isNotEmpty) {
      steps.last.add(line);
    }
  }
  return steps.map((s) => _Step(s.join('\n'))).toList();
}

/// The `options:` list of the `track` workflow_dispatch input.
List<String> _trackOptions(String workflow) {
  final lines = _activeHashCommentLines(workflow);
  final trackAt = lines.indexWhere((l) => l.trim() == 'track:');
  expect(trackAt, greaterThanOrEqualTo(0), reason: 'no track input');
  final trackIndent = lines[trackAt].indexOf('track:');
  final options = <String>[];
  var inOptions = false;
  for (final line in lines.skip(trackAt + 1)) {
    final indent = line.length - line.trimLeft().length;
    if (indent <= trackIndent) break; // next input
    final trimmed = line.trim();
    if (trimmed == 'options:') {
      inOptions = true;
    } else if (inOptions && trimmed.startsWith('- ')) {
      options.add(trimmed.substring(2).trim());
    } else {
      inOptions = false;
    }
  }
  return options;
}

String? _trackDefault(String workflow) {
  final lines = _activeHashCommentLines(workflow);
  final trackAt = lines.indexWhere((l) => l.trim() == 'track:');
  final trackIndent = lines[trackAt].indexOf('track:');
  for (final line in lines.skip(trackAt + 1)) {
    final indent = line.length - line.trimLeft().length;
    if (indent <= trackIndent) break;
    final m = RegExp(r'^\s*default:\s*(\S+)').firstMatch(line);
    if (m != null) return m.group(1);
  }
  return null;
}

void main() {
  group('Android release config (text check of build.gradle.kts)', () {
    late String gradle;

    setUp(() => gradle = _stripKotlinComments(_read(_gradlePath)));

    test('targetSdk never drops below $_minTargetSdk', () {
      final assignments = RegExp(r'^\s*targetSdk\s*=\s*(.+?)\s*$',
              multiLine: true)
          .allMatches(gradle)
          .map((m) => m.group(1)!)
          .toList();
      expect(assignments, hasLength(1),
          reason: 'expected exactly one targetSdk assignment');
      final value = assignments.single;

      final literal = int.tryParse(value);
      final floor = RegExp(r'^maxOf\(\s*flutter\.targetSdkVersion\s*,\s*(\d+)\s*\)$')
          .firstMatch(value);
      final effectiveFloor =
          literal ?? (floor == null ? null : int.parse(floor.group(1)!));

      expect(effectiveFloor, isNotNull,
          reason: 'targetSdk = $value does not pin a minimum. Use a literal '
              'or maxOf(flutter.targetSdkVersion, $_minTargetSdk).');
      expect(effectiveFloor, greaterThanOrEqualTo(_minTargetSdk),
          reason: 'targetSdk = $value allows a level Play rejects');
    });

    test('release build is minified with proguard-rules.pro', () {
      final buildTypes = _block(gradle, RegExp(r'\bbuildTypes\s*\{'));
      expect(buildTypes, isNotNull, reason: 'no buildTypes block');
      final release = _block(buildTypes!, RegExp(r'\brelease\s*\{'));
      expect(release, isNotNull, reason: 'no release build type');

      expect(release, matches(RegExp(r'\bisMinifyEnabled\s*=\s*true\b')));
      // Arguments of proguardFiles(...), allowing one level of nested calls
      // such as getDefaultProguardFile("...").
      final call = RegExp(r'proguardFiles\s*\(([^()]*(?:\([^()]*\)[^()]*)*)\)')
          .firstMatch(release!)
          ?.group(1);
      expect(call, isNotNull, reason: 'release has no proguardFiles(...) call');
      expect(call, contains('"proguard-rules.pro"'));
    });

    test('release tasks fail without the release signing key', () {
      final guard = _block(gradle, RegExp(r'gradle\.taskGraph\.whenReady\s*\{'));
      expect(guard, isNotNull,
          reason: 'no gradle.taskGraph.whenReady guard; a release build '
              'would silently fall back to debug signing');

      expect(guard, contains('"bundleRelease"'));
      expect(guard, contains('"assembleRelease"'));
      expect(guard, contains('!hasReleaseSigning()'));
      expect(guard,
          matches(RegExp(r'System\.getenv\(\s*"ALLOW_DEBUG_SIGNED_RELEASE"\s*\)'
              r'\s*!=\s*"true"')));
      expect(guard, matches(RegExp(r'throw\s+GradleException\s*\(')));
      expect(guard, contains('Release signing key not found'));
    });
  });

  group('R8 keep rules (text check of proguard-rules.pro)', () {
    late List<String> rules;

    setUp(() => rules = _activeHashCommentLines(_read(_proguardPath))
        .map((l) => l.trim().replaceAll(RegExp(r'\s+'), ' '))
        .toList());

    for (final pkg in ['com.google.mediapipe', 'com.google.protobuf']) {
      test('keeps $pkg.** for the on-device model', () {
        expect(rules, contains('-keep class $pkg.** { *; }'));
      });
    }

    test('does not warn-fail on protobuf', () {
      expect(rules, contains('-dontwarn com.google.protobuf.**'));
    });
  });

  group('Play deploy workflow (text check of deploy-to-play-store.yml)', () {
    late String workflow;
    late List<_Step> steps;

    setUp(() {
      workflow = _read(_workflowPath);
      steps = _workflowSteps(workflow);
    });

    int stepIndex(String name) {
      final i = steps.indexWhere((s) => s.name == name);
      expect(i, greaterThanOrEqualTo(0), reason: 'no "$name" step');
      return i;
    }

    test('manual track choices do not include production', () {
      final options = _trackOptions(workflow);
      expect(options, isNotEmpty, reason: 'track input has no options');
      expect(options, isNot(contains('production')));
      expect(options, contains('internal'));
    });

    test('manual track defaults to internal', () {
      expect(_trackDefault(workflow), 'internal');
    });

    test('Play upload falls back to internal and cannot reach production', () {
      final upload = steps[stepIndex('Upload to Google Play Console')].text;
      final track = RegExp(r'^\s*track:\s*(.+?)\s*$', multiLine: true)
          .firstMatch(upload)
          ?.group(1);
      expect(track, isNotNull, reason: 'upload step sets no track');
      expect(
        track,
        matches(RegExp(r"^\$\{\{\s*inputs\.track\s*\|\|\s*'internal'\s*\}\}$")),
        reason: 'track must come from the input (no production option) and '
            'fall back to internal for tag pushes',
      );
    });

    test('no active line of the workflow names the production track', () {
      final mentions = _activeHashCommentLines(workflow)
          .where((l) => l.contains('production'))
          .toList();
      expect(mentions, isEmpty,
          reason: 'production must only be reached by promoting in Play '
              'Console with a staged rollout');
    });

    test('flutter test runs, and must pass, before any release build', () {
      final testAt = steps.indexWhere((s) => RegExp(
            r'^\s*run:\s*flutter test\b',
            multiLine: true,
          ).hasMatch(s.text));
      expect(testAt, greaterThanOrEqualTo(0), reason: 'no flutter test step');
      final testStep = steps[testAt].text;
      expect(testStep, isNot(contains('continue-on-error')));
      expect(testStep, isNot(contains('|| true')));
      expect(testStep, isNot(matches(RegExp(r'^\s*if:', multiLine: true))),
          reason: 'the test step must not be conditional');

      expect(testAt, lessThan(stepIndex('Build release AAB')));
      expect(testAt, lessThan(stepIndex('Build release APK')));
    });

    test('flutter test runs after every pubspec asset it needs exists', () {
      // pubspec.yaml bundles .env as an asset, but .env is gitignored and
      // only recreated from a secret by a later step. `flutter test` builds
      // the asset bundle and exits 1 with "No file or variants found for
      // asset: .env" when it is missing, so the test step must come after.
      final pubspec = _read('pubspec.yaml');
      final bundlesEnv =
          RegExp(r'^\s*-\s*\.env\s*$', multiLine: true).hasMatch(pubspec);
      if (!bundlesEnv) return;

      final testAt = steps.indexWhere((s) => RegExp(
            r'^\s*run:\s*flutter test\b',
            multiLine: true,
          ).hasMatch(s.text));
      expect(testAt, greaterThanOrEqualTo(0), reason: 'no flutter test step');
      expect(testAt, greaterThan(stepIndex('Recreate .env file')),
          reason: '"flutter test" runs before .env is recreated, so CI fails '
              'to build the asset bundle on a clean checkout');
    });
  });
}
