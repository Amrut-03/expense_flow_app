import 'dart:io';

import 'package:expense_flow_app/core/config/feature_flags.dart';
import 'package:expense_flow_app/features/sms_capture/data/datasources/method_channel_sms_inbox.dart';
import 'package:flutter_test/flutter_test.dart';

/// Removes XML comments so a permission that is only mentioned in a comment
/// is not mistaken for a declaration.
String _withoutComments(String xml) =>
    xml.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');

/// Every `<uses-permission .../>` element (self-closing or not).
Iterable<String> _usesPermissions(String xml) => RegExp(
  r'<uses-permission\b[^>]*>',
).allMatches(_withoutComments(xml)).map((m) => m.group(0)!);

const _readSms = 'android:name="android.permission.READ_SMS"';

void main() {
  group('FeatureFlags.smsCapture', () {
    test('is off when no --dart-define is given', () {
      // `flutter test` here runs without --dart-define=SMS_CAPTURE=true, as
      // `flutter build appbundle --release` does by default.
      expect(FeatureFlags.smsCapture, isFalse);
    });

    test('MethodChannelSmsInbox reports unsupported and reads nothing', () async {
      final inbox = MethodChannelSmsInbox();
      expect(inbox.isSupported, isFalse);
      // None of these may reach the platform channel when unsupported; a
      // channel call would throw MissingPluginException in a unit test.
      expect(await inbox.hasPermission(), isFalse);
      expect(await inbox.requestPermission(), isFalse);
      expect(await inbox.readSince(DateTime(2026, 12, 1)), isEmpty);
    });
  });

  // Text checks on the manifest sources. They do not run the Gradle
  // manifest merger; they guard against the release override being deleted
  // or edited by mistake.
  group('Android manifests', () {
    test('release override removes READ_SMS with tools:node="remove"', () {
      final file = File('android/app/src/release/AndroidManifest.xml');
      expect(file.existsSync(), isTrue, reason: '${file.path} is missing');
      final xml = file.readAsStringSync();

      expect(
        xml,
        contains('xmlns:tools="http://schemas.android.com/tools"'),
        reason: 'tools namespace must be declared for tools:node',
      );
      final readSms = _usesPermissions(
        xml,
      ).where((e) => e.contains(_readSms)).toList();
      expect(readSms, hasLength(1));
      expect(readSms.single, contains('tools:node="remove"'));
    });

    test('main manifest still declares READ_SMS for debug builds', () {
      final file = File('android/app/src/main/AndroidManifest.xml');
      expect(file.existsSync(), isTrue);
      final readSms = _usesPermissions(
        file.readAsStringSync(),
      ).where((e) => e.contains(_readSms)).toList();
      expect(readSms, hasLength(1));
      expect(readSms.single, isNot(contains('tools:node')));
    });

    test('no other source set re-adds READ_SMS', () {
      final src = Directory('android/app/src');
      final offenders = <String>[];
      for (final entity in src.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('AndroidManifest.xml')) {
          continue;
        }
        final path = entity.path.replaceAll(r'\', '/');
        if (path.endsWith('src/main/AndroidManifest.xml') ||
            path.endsWith('src/release/AndroidManifest.xml')) {
          continue;
        }
        final hits = _usesPermissions(
          entity.readAsStringSync(),
        ).where((e) => e.contains(_readSms) && !e.contains('tools:node'));
        if (hits.isNotEmpty) offenders.add(path);
      }
      // debug/profile manifests may keep it; only flag release-like sets.
      offenders.removeWhere(
        (p) => p.contains('/src/debug/') || p.contains('/src/profile/'),
      );
      expect(offenders, isEmpty);
    });
  });
}
