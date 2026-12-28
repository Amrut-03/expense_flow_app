// The account-deletion strings exist in every language, are not empty, and
// the Hindi and Marathi ones are actually translated (Devanagari).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _keys = [
  'settings_deleteAccount',
  'settings_deleteAccountQuestion',
  'settings_deleteAccountBody',
  'settings_deleteAccountPasswordHint',
  'settings_deleteAccountGoogleNote',
  'settings_deleteAccountConfirm',
  'settings_accountDeleted',
];

Map<String, dynamic> _arb(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
        as Map<String, dynamic>;

final _devanagari = RegExp(r'[\u0900-\u097F]');

void main() {
  for (final locale in ['en', 'hi', 'mr']) {
    test('$locale has all 7 keys, non-empty', () {
      final arb = _arb(locale);
      for (final key in _keys) {
        expect(arb[key], isA<String>(), reason: '$locale: $key');
        expect((arb[key] as String).trim(), isNotEmpty, reason: key);
      }
    });
  }

  for (final locale in ['hi', 'mr']) {
    test('$locale strings are in Devanagari and differ from English', () {
      final en = _arb('en');
      final arb = _arb(locale);
      for (final key in _keys) {
        final value = arb[key] as String;
        expect(_devanagari.hasMatch(value), isTrue, reason: '$locale: $key');
        expect(value, isNot(en[key]), reason: '$locale: $key untranslated');
      }
    });
  }

  test('no account-deletion key exists in only some languages', () {
    Set<String> keys(String l) => _arb(l).keys
        .where(
          (k) =>
              k.startsWith('settings_deleteAccount') ||
              k.startsWith('settings_accountDeleted'),
        )
        .toSet();
    expect(keys('en'), _keys.toSet());
    expect(keys('hi'), keys('en'));
    expect(keys('mr'), keys('en'));
  });
}
