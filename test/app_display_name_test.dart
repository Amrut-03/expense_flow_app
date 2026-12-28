// Text checks of the platform files: the name shown under the launcher icon.
//
// These read AndroidManifest.xml, Info.plist and the app title sources as
// plain text. They do not build the app, so they only prove what the files
// say, not what a merged manifest or a signed build ends up with.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _expectedName = 'ExpenseFlow';

String _read(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path is missing');
  return file.readAsStringSync();
}

/// The opening `<application ...>` tag, or null when the manifest has none.
String? _applicationTag(String manifest) =>
    RegExp(r'<application\b[^>]*>', dotAll: true)
        .firstMatch(manifest)
        ?.group(0);

String? _androidLabel(String tag) =>
    RegExp(r'android:label\s*=\s*"([^"]*)"').firstMatch(tag)?.group(1);

void main() {
  group('Android launcher label (text check of AndroidManifest.xml)', () {
    test('main manifest <application> android:label is ExpenseFlow', () {
      final tag = _applicationTag(
        _read('android/app/src/main/AndroidManifest.xml'),
      );
      expect(tag, isNotNull, reason: 'main manifest has no <application>');
      expect(_androidLabel(tag!), _expectedName);
    });

    test('no build-type manifest overrides the <application> label', () {
      final manifests = Directory('android/app/src')
          .listSync()
          .whereType<Directory>()
          .map((d) => File('${d.path}/AndroidManifest.xml'))
          .where((f) => f.existsSync())
          .toList();
      expect(manifests, isNotEmpty);

      for (final file in manifests) {
        final tag = _applicationTag(file.readAsStringSync());
        if (tag == null) continue;
        final label = _androidLabel(tag);
        if (label == null) continue;
        expect(
          label,
          _expectedName,
          reason: '${file.path} sets a different <application> android:label',
        );
      }
    });
  });

  group('iOS home screen name (text check of Info.plist)', () {
    test('CFBundleDisplayName is ExpenseFlow', () {
      final plist = _read('ios/Runner/Info.plist');
      final match = RegExp(
        r'<key>CFBundleDisplayName</key>\s*<string>([^<]*)</string>',
      ).firstMatch(plist);
      expect(match, isNotNull, reason: 'CFBundleDisplayName not found');
      expect(match!.group(1), _expectedName);
    });
  });

  group('In-app title (text check of lib/ sources)', () {
    test('MaterialApp title literal in main.dart is ExpenseFlow', () {
      final source = _read('lib/main.dart');
      final titles = RegExp(r"\btitle:\s*'([^']*)'")
          .allMatches(source)
          .map((m) => m.group(1))
          .toList();
      expect(titles, isNotEmpty, reason: 'no title: literal in main.dart');
      expect(titles, everyElement(_expectedName));
    });

    test('appTitle used by onGenerateTitle is ExpenseFlow in every locale',
        () {
      final arbs = Directory('lib/l10n')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.arb'))
          .toList();
      expect(arbs, isNotEmpty);
      for (final arb in arbs) {
        final match = RegExp(r'"appTitle"\s*:\s*"([^"]*)"')
            .firstMatch(arb.readAsStringSync());
        expect(match, isNotNull, reason: '${arb.path} has no appTitle');
        expect(match!.group(1), _expectedName, reason: arb.path);
      }
    });
  });
}
