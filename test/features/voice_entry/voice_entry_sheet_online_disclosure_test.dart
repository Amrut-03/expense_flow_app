// Guards the online-recognition disclosure in the voice entry sheet.
//
// When the on-device language pack is missing, the sheet offers "Use online
// recognition". The note explaining that the recording goes to the phone's
// speech service (e.g. Google) must be on screen BEFORE that tap, because the
// tap is the user's consent and immediately starts streaming the microphone
// online. Previously the note only appeared after online listening had begun.
//
// The sheet is pumped through the public `VoiceEntrySheet.show` entry point
// with a fake recogniser whose listen calls are driven by completers, so each
// phase (idle, listening, failed) can be inspected without real audio.

import 'dart:async';

import 'package:expense_flow_app/core/theme/app_colors.dart';
import 'package:expense_flow_app/core/theme/theme_cubit.dart';
import 'package:expense_flow_app/features/voice_entry/domain/entities/voice_expense_draft.dart';
import 'package:expense_flow_app/features/voice_entry/domain/services/speech_recognizer.dart';
import 'package:expense_flow_app/features/voice_entry/domain/usecases/parse_voice_expense_usecase.dart';
import 'package:expense_flow_app/features/voice_entry/presentation/cubit/voice_entry_cubit.dart';
import 'package:expense_flow_app/features/voice_entry/presentation/widgets/voice_entry_sheet.dart';
import 'package:expense_flow_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/in_memory_expense_repository.dart';

typedef _Result = ({String? transcript, SpeechFailure? failure});

const _disclosureKey = Key('voice_onlineDisclosure');

/// ThemeCubit without Hive or Firestore: always the light palette.
class _FakeThemeCubit extends Cubit<ThemeState> implements ThemeCubit {
  _FakeThemeCubit() : super(ThemeState(AppThemeMode.light, NeuPalette.light));

  @override
  Future<void> toggle(bool isDark) async {}
}

/// Records every listen call; each call waits on its own completer.
class _ControlledRecognizer implements SpeechRecognizer {
  final Completer<SpeechFailure?> init = Completer();
  final List<bool> onDeviceCalls = [];
  final List<Completer<_Result>> pending = [];

  @override
  Future<SpeechFailure?> initialize() => init.future;

  @override
  Future<_Result> listen({
    required String localeId,
    required bool onDevice,
    required void Function(String text) onPartial,
  }) {
    onDeviceCalls.add(onDevice);
    final c = Completer<_Result>();
    pending.add(c);
    return c.future;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}
}

class _Harness {
  _Harness(this.recognizer);
  final _ControlledRecognizer recognizer;
  late AppLocalizations l10n;
  VoiceExpenseDraft? popped;
  bool didPop = false;
}

Future<_Harness> _openSheet(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final h = _Harness(_ControlledRecognizer());
  final theme = _FakeThemeCubit();
  addTearDown(theme.close);

  await tester.pumpWidget(
    BlocProvider<ThemeCubit>.value(
      value: theme,
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              h.l10n = AppLocalizations.of(context);
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      h.popped = await VoiceEntrySheet.show(
                        context,
                        create: () => VoiceEntryCubit(
                          recognizer: h.recognizer,
                          parse: ParseVoiceExpenseUseCase(
                            expenseRepository: InMemoryExpenseRepository(),
                          ),
                          categoryIds: const [
                            'food',
                            'transport',
                            'bills',
                            'other',
                          ],
                          localeId: 'en-IN',
                        ),
                      );
                      h.didPop = true;
                    },
                    child: const Text('open'),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return h;
}

/// Drives the sheet to failed + languageUnavailableOffline + onDevice.
Future<_Harness> _openSheetWithMissingLanguagePack(WidgetTester tester) async {
  final h = await _openSheet(tester);
  h.recognizer.init.complete(null);
  await tester.pumpAndSettle();
  expect(h.recognizer.onDeviceCalls, [true]);
  h.recognizer.pending.single.complete((
    transcript: null,
    failure: SpeechFailure.languageUnavailableOffline,
  ));
  await tester.pumpAndSettle();
  return h;
}

void main() {
  group('VoiceEntrySheet online-recognition disclosure', () {
    testWidgets(
      'is shown above "Use online recognition" before any online listen',
      (tester) async {
        final h = await _openSheetWithMissingLanguagePack(tester);
        final l10n = h.l10n;

        // The failure explains the missing pack.
        expect(find.text(l10n.voice_offlineUnavailable), findsOneWidget);

        final disclosure = find.byKey(_disclosureKey);
        final useOnline = find.text(l10n.voice_useOnline);
        expect(disclosure, findsOneWidget);
        expect(useOnline, findsOneWidget);
        expect(find.text(l10n.voice_onlineNote), findsOneWidget);
        expect(
          (tester.widget<Text>(disclosure)).data,
          l10n.voice_onlineNote,
        );

        // Visible and read before the button, not hidden or below it.
        expect(disclosure.hitTestable(), findsOneWidget);
        expect(
          tester.getBottomLeft(disclosure).dy,
          lessThanOrEqualTo(tester.getTopLeft(useOnline).dy),
        );

        // Nothing has been sent online yet: only the on-device attempt.
        expect(h.recognizer.onDeviceCalls, [true]);
        expect(h.recognizer.onDeviceCalls, isNot(contains(false)));
      },
    );

    testWidgets(
      'tapping "Use online recognition" is what starts the online listen',
      (tester) async {
        final h = await _openSheetWithMissingLanguagePack(tester);
        final l10n = h.l10n;
        expect(find.byKey(_disclosureKey), findsOneWidget);
        expect(h.recognizer.onDeviceCalls, [true]);

        await tester.tap(find.text(l10n.voice_useOnline));
        await tester.pumpAndSettle();

        expect(h.recognizer.onDeviceCalls, [true, false]);
        // Now listening online: the opt-in button and its disclosure go away,
        // the footer keeps the online note visible.
        expect(find.text(l10n.voice_useOnline), findsNothing);
        expect(find.byKey(_disclosureKey), findsNothing);
        expect(find.text(l10n.voice_listening), findsOneWidget);
        expect(find.text(l10n.voice_onlineNote), findsOneWidget);

        h.recognizer.pending.last.complete((
          transcript: 'petrol 500',
          failure: null,
        ));
        await tester.pumpAndSettle();

        expect(h.didPop, isTrue);
        expect(h.popped?.amount, 500);
        expect(h.popped?.categoryId, 'transport');
      },
    );

    testWidgets('is not shown while idle or listening on-device', (
      tester,
    ) async {
      final h = await _openSheet(tester);
      final l10n = h.l10n;

      // Idle: the recogniser is still initialising.
      expect(find.text(l10n.voice_tapToSpeak), findsOneWidget);
      expect(find.byKey(_disclosureKey), findsNothing);
      expect(find.text(l10n.voice_onlineNote), findsNothing);
      expect(find.text(l10n.voice_useOnline), findsNothing);
      expect(find.text(l10n.voice_examples), findsOneWidget);

      // Listening on-device.
      h.recognizer.init.complete(null);
      await tester.pumpAndSettle();
      expect(h.recognizer.onDeviceCalls, [true]);
      expect(find.text(l10n.voice_listening), findsOneWidget);
      expect(find.byKey(_disclosureKey), findsNothing);
      expect(find.text(l10n.voice_onlineNote), findsNothing);
      expect(find.text(l10n.voice_useOnline), findsNothing);

      // A different failure (nothing heard) does not offer online either.
      h.recognizer.pending.single.complete((
        transcript: null,
        failure: SpeechFailure.noMatch,
      ));
      await tester.pumpAndSettle();
      expect(find.text(l10n.voice_noMatch), findsOneWidget);
      expect(find.byKey(_disclosureKey), findsNothing);
      expect(find.text(l10n.voice_useOnline), findsNothing);
    });
  });
}
