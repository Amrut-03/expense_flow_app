// Text checks of docs/play-production-access-draft.md, the draft answers for
// Google Play's production-access form.
//
// These read the Markdown as plain text. They cannot prove an answer is true;
// they only stop claims the app does not back up (crash reporting it does not
// include, a log report it does not show, data that never leaves the phone)
// from creeping back into the answers, and check that what must be disclosed
// is still there.
//
// Only the answer lines are checked: blockquote lines starting with `>`. The
// notes around them (for example the "Don't claim" warning) may name the
// very things the answers must not claim.
//
// To run these checks against another copy of the document:
//   flutter test --no-pub \
//     --dart-define=PLAY_ACCESS_DOC=/path/to/copy.md \
//     test/docs/play_production_access_draft_test.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _defaultDocPath = 'docs/play-production-access-draft.md';
const _featureFlagsPath = 'lib/core/config/feature_flags.dart';

/// The document under test; [_defaultDocPath] unless overridden with
/// `--dart-define=PLAY_ACCESS_DOC=...`.
String _docPath() => const String.fromEnvironment(
  'PLAY_ACCESS_DOC',
  defaultValue: _defaultDocPath,
);

String _read(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path is missing');
  return file.readAsStringSync();
}

/// The text of every answer line (`> ...`), without the `>` marker.
List<String> _answers(String doc) => doc
    .split('\n')
    .map((l) => l.trimLeft())
    .where((l) => l.startsWith('>'))
    .map((l) => l.substring(1).trim())
    .where((l) => l.isNotEmpty)
    .toList();

/// Answer lines matching [pattern], for failure messages.
List<String> _matching(List<String> answers, RegExp pattern) =>
    answers.where(pattern.hasMatch).toList();

final _devanagari = RegExp(r'[\u0900-\u097F]');

/// Text inside straight or curly double quotes.
final _quoted = RegExp(r'["“]([^"”]+)["”]');

void main() {
  late String doc;
  late List<String> answers;

  setUpAll(() {
    doc = _read(_docPath());
    answers = _answers(doc);
  });

  test('the document has answer lines to check', () {
    expect(answers, isNotEmpty, reason: 'no `>` answer lines found');
  });

  test('answers do not claim Firebase Crashlytics crash reporting', () {
    expect(_matching(answers, RegExp('crashlytics', caseSensitive: false)),
        isEmpty);
  });

  test('answers do not claim an in-app log report', () {
    expect(_matching(answers, RegExp(r'log\s+report', caseSensitive: false)),
        isEmpty);
  });

  test('answers do not claim that data never leaves the phone', () {
    final claim = RegExp(
      r'stays?\b[^.]*\bon\s+(the|your)\s+(phone|device)'
      r'|\bnever\s+(leaves?|uploads?|sends?|shares?)\b'
      r'|\bwithout\s+sending\s+(your\s+)?data\s+anywhere'
      r'|\bnothing\s+leaves\b'
      r'|\bonly\s+on\s+(the|your)\s+(phone|device)\b',
      caseSensitive: false,
    );
    expect(_matching(answers, claim), isEmpty);
  });

  test('answers disclose Firebase sync for signed-in users', () {
    final sync = RegExp(
      r'\bsync[^.]*\bFirebase\b|\bFirebase\b[^.]*\bsync',
      caseSensitive: false,
    );
    expect(_matching(answers, sync), isNotEmpty);
  });

  test('answers describe SMS reading as off', () {
    final off = RegExp(
      r'\bSMS\b[^.]*\b(turned\s+off|switched\s+off|disabled|is\s+off)\b',
      caseSensitive: false,
    );
    expect(_matching(answers, off), isNotEmpty);
  });

  test('a Hindi/Marathi voice example is written in Devanagari', () {
    final examples = [
      for (final line in answers)
        if (RegExp('voice', caseSensitive: false).hasMatch(line) &&
            RegExp('hindi|marathi', caseSensitive: false).hasMatch(line))
          for (final m in _quoted.allMatches(line)) m.group(1)!,
    ];
    expect(examples, isNotEmpty,
        reason: 'no quoted voice example next to Hindi or Marathi');
    expect(
      examples.where((e) => !_devanagari.hasMatch(e)).toList(),
      isEmpty,
      reason: 'examples labelled Hindi/Marathi must be in Devanagari',
    );
  });

  test('TODO markers remain while the title says draft, and only then', () {
    final title = doc
        .split('\n')
        .firstWhere((l) => l.startsWith('# '), orElse: () => '');
    expect(title, isNotEmpty, reason: 'no `# ` title line');
    final isDraft = RegExp(r'\bdraft\b', caseSensitive: false).hasMatch(title);
    final hasTodo = doc.contains('TODO');
    expect(
      hasTodo,
      isDraft,
      reason: isDraft
          ? 'title says draft but no TODO is left: fill-in points were lost'
          : 'title no longer says draft but TODO markers remain',
    );
  });

  test('no placeholder square brackets such as [N] remain', () {
    // `[text](url)` links are fine; a bare `[...]` is a placeholder.
    final placeholder = RegExp(r'\[[^\]\n]*\](?!\()');
    expect(placeholder.allMatches(doc).map((m) => m.group(0)).toList(),
        isEmpty);
  });

  test('answers do not offer the AI model while release builds turn it off',
      () {
    // FeatureFlags.generativeAi defaults to off: release builds never offer
    // the model download and answer from computed figures only.
    final flags = _read(_featureFlagsPath);
    final flag = RegExp(
      r"generativeAi\s*=\s*bool\.fromEnvironment\(\s*'GENERATIVE_AI'"
      r'\s*(,\s*defaultValue:\s*(true|false)\s*)?\)',
    ).firstMatch(flags);
    expect(flag, isNotNull,
        reason: 'FeatureFlags.generativeAi not found in $_featureFlagsPath');
    final onByDefault = flag!.group(2) == 'true';
    if (onByDefault) return;

    final modelClaim = RegExp(
      r'\b(AI\s+)?model\s+download|\bon-device\s+AI\s+model'
      r'|\bdownloaded\s+only\s+if\s+you\s+choose',
      caseSensitive: false,
    );
    expect(_matching(answers, modelClaim), isEmpty);
  });
}
