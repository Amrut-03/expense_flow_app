// The online-recognition note is the only disclosure shown before the user
// lets the microphone stream to the phone's speech service. It must say where
// the audio goes and must not promise that expense data stays on the phone:
// the spoken sentence is expense data, and expenses sync to the cloud.
//
// Checked twice: through the generated AppLocalizations (what ships) and in
// the .arb sources (so a stale regeneration cannot hide a regression).

import 'dart:convert';
import 'dart:io';

import 'package:expense_flow_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Expectation = ({
  String code,
  List<String> forbidden,
  List<String> required,
});

const List<_Expectation> _cases = [
  (
    code: 'en',
    forbidden: ['stays on your phone', 'stays on the phone', 'Expense data'],
    required: ['speech service', 'Google', 'internet'],
  ),
  (
    code: 'hi',
    forbidden: ['फ़ोन पर ही रहता', 'फोन पर ही रहता', 'खर्च का डेटा'],
    required: ['स्पीच सेवा', 'Google', 'इंटरनेट'],
  ),
  (
    code: 'mr',
    forbidden: ['फोनवरच राहतो', 'फ़ोनवरच राहतो', 'खर्चाचा डेटा'],
    required: ['स्पीच सेव', 'Google', 'इंटरनेट'],
  ),
];

void _check(String code, String note, _Expectation e) {
  for (final phrase in e.forbidden) {
    expect(
      note.contains(phrase),
      isFalse,
      reason: '$code voice_onlineNote must not claim "$phrase": $note',
    );
  }
  for (final phrase in e.required) {
    expect(
      note.contains(phrase),
      isTrue,
      reason: '$code voice_onlineNote must mention "$phrase": $note',
    );
  }
}

void main() {
  group('voice_onlineNote', () {
    for (final e in _cases) {
      test('${e.code}: generated string discloses the speech service', () {
        final note = lookupAppLocalizations(Locale(e.code)).voice_onlineNote;
        expect(note.trim(), isNotEmpty);
        _check(e.code, note, e);
      });

      test('${e.code}: arb source matches the same rules', () {
        final arb =
            jsonDecode(File('lib/l10n/app_${e.code}.arb').readAsStringSync())
                as Map<String, dynamic>;
        final note = arb['voice_onlineNote'] as String;
        _check(e.code, note, e);
        expect(
          lookupAppLocalizations(Locale(e.code)).voice_onlineNote,
          note,
          reason: 'generated localizations are out of date for ${e.code}',
        );
      });
    }
  });
}
