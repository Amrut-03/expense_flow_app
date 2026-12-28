// The "Report this answer" strings exist in every shipped language, and the
// disclosure says what is sent before anything is sent.
//
// Reads the .arb sources and also checks the generated AppLocalizations
// classes match them (catches a forgotten `flutter gen-l10n`).

import 'dart:convert';
import 'dart:io';

import 'package:expense_flow_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _keys = [
  'chat_report',
  'chat_reportTitle',
  'chat_reportBody',
  'chat_reportWrongFigures',
  'chat_reportOffensive',
  'chat_reportAdvice',
  'chat_reportOther',
  'chat_reportSend',
  'chat_reportCancel',
  'chat_reportSent',
  'chat_reportFailed',
];

const _languages = ['en', 'hi', 'mr'];

Map<String, dynamic> _arb(String lang) =>
    jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
        as Map<String, dynamic>;

String _generated(AppLocalizations l, String key) => switch (key) {
  'chat_report' => l.chat_report,
  'chat_reportTitle' => l.chat_reportTitle,
  'chat_reportBody' => l.chat_reportBody,
  'chat_reportWrongFigures' => l.chat_reportWrongFigures,
  'chat_reportOffensive' => l.chat_reportOffensive,
  'chat_reportAdvice' => l.chat_reportAdvice,
  'chat_reportOther' => l.chat_reportOther,
  'chat_reportSend' => l.chat_reportSend,
  'chat_reportCancel' => l.chat_reportCancel,
  'chat_reportSent' => l.chat_reportSent,
  'chat_reportFailed' => l.chat_reportFailed,
  _ => throw ArgumentError(key),
};

void main() {
  test('there are eleven chat_report* keys in the English source', () {
    final found = _arb('en').keys.where((k) => k.startsWith('chat_report'));
    expect(found.toSet(), _keys.toSet());
    expect(_keys, hasLength(11));
  });

  for (final lang in _languages) {
    test('$lang: every chat_report* key exists and is non-empty', () {
      final arb = _arb(lang);
      for (final key in _keys) {
        expect(arb[key], isA<String>(), reason: '$lang is missing $key');
        expect((arb[key] as String).trim(), isNotEmpty, reason: '$lang $key');
      }
    });

    test('$lang: generated strings match the .arb', () {
      final arb = _arb(lang);
      final l10n = lookupAppLocalizations(Locale(lang));
      for (final key in _keys) {
        expect(_generated(l10n, key), arb[key], reason: '$lang $key');
      }
    });
  }

  test('en disclosure says the question and the answer are sent', () {
    final body = (_arb('en')['chat_reportBody'] as String).toLowerCase();
    expect(body, contains('question'));
    expect(body, contains('answer'));
    expect(body, contains('sent'));
  });

  test('hi disclosure says the question (सवाल) and answer (जवाब) are sent', () {
    final body = _arb('hi')['chat_reportBody'] as String;
    expect(body, contains('सवाल'));
    expect(body, contains('जवाब'));
    expect(body, contains('भेजा'));
  });

  test(
    'mr disclosure says the question (प्रश्न) and answer (उत्तर) are sent',
    () {
      final body = _arb('mr')['chat_reportBody'] as String;
      expect(body, contains('प्रश्न'));
      expect(body, contains('उत्तर'));
      expect(body, contains('पाठवले'));
    },
  );

  test('hi and mr are translated, not English copies', () {
    final en = _arb('en');
    for (final lang in ['hi', 'mr']) {
      final arb = _arb(lang);
      for (final key in _keys) {
        expect(arb[key], isNot(en[key]), reason: '$lang $key is English');
      }
    }
  });
}
