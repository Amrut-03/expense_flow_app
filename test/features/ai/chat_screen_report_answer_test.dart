// "Report this answer" in the AI chat (Google Play AI-generated content
// policy: users must be able to flag AI output in the app).
//
// ChatScreen is pumped with a fake ChatBloc seeded with a fixed conversation
// and a fake AiReportRepository behind the real ReportAiAnswerUseCase.

import 'package:dartz/dartz.dart';
import 'package:expense_flow_app/core/config/feature_flags.dart';
import 'package:expense_flow_app/core/error/failures.dart';
import 'package:expense_flow_app/core/theme/app_colors.dart';
import 'package:expense_flow_app/core/theme/theme_cubit.dart';
import 'package:expense_flow_app/features/ai/domain/entities/ai_answer_report.dart';
import 'package:expense_flow_app/features/ai/domain/repositories/ai_report_repository.dart';
import 'package:expense_flow_app/features/ai/domain/usecases/report_ai_answer_usecase.dart';
import 'package:expense_flow_app/features/ai/presentation/bloc/chat_bloc.dart';
import 'package:expense_flow_app/features/ai/presentation/bloc/chat_state.dart';
import 'package:expense_flow_app/features/ai/presentation/cubit/ai_model_cubit.dart';
import 'package:expense_flow_app/features/ai/presentation/screens/chat_screen.dart';
import 'package:expense_flow_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeThemeCubit extends Cubit<ThemeState> implements ThemeCubit {
  _FakeThemeCubit() : super(ThemeState(AppThemeMode.light, NeuPalette.light));

  @override
  Future<void> toggle(bool isDark) async {}
}

class _FakeAiModelCubit extends Cubit<AiModelState> implements AiModelCubit {
  _FakeAiModelCubit()
    : super(const AiModelState(phase: AiModelPhase.notInstalled));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Holds a fixed ChatState; no model, no retrieval.
class _SeededChatBloc extends Cubit<ChatState> implements ChatBloc {
  _SeededChatBloc(super.initial);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingReportRepository implements AiReportRepository {
  _RecordingReportRepository({this.fail = false});

  final bool fail;
  final submitted = <AiAnswerReport>[];

  @override
  Future<Either<Failure, void>> submit(AiAnswerReport report) async {
    submitted.add(report);
    return fail
        ? const Left(ServerFailure('permission-denied'))
        : const Right(null);
  }
}

const _q1 = 'How much did I spend on food in March?';
const _a1 = 'You spent ₹4,250.50 on Food in March 2026.';
const _q2 = 'And on travel?';
const _a2 = 'You spent ₹1,200 on Travel in March 2026.';
const _err = 'Something went wrong. Please try again.';

const _reportKey = Key('chat_reportAnswer');
const _disclosureKey = Key('chat_reportDisclosure');

const _sent = 'Thanks, your report will be sent to the developer.';
const _failed = "Couldn't send the report. Please try again.";

Future<_RecordingReportRepository> _pumpChat(
  WidgetTester tester,
  ChatState state, {
  bool failing = false,
}) async => (await _pump(tester, state, failing: failing)).$1;

Future<_SeededChatBloc> _pumpChatBloc(
  WidgetTester tester,
  ChatState state,
) async => (await _pump(tester, state)).$2;

Future<(_RecordingReportRepository, _SeededChatBloc)> _pump(
  WidgetTester tester,
  ChatState state, {
  bool failing = false,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final theme = _FakeThemeCubit();
  final model = _FakeAiModelCubit();
  final chat = _SeededChatBloc(state);
  addTearDown(theme.close);
  addTearDown(model.close);
  addTearDown(chat.close);

  final repo = _RecordingReportRepository(fail: failing);

  await tester.pumpWidget(
    RepositoryProvider<ReportAiAnswerUseCase>.value(
      value: ReportAiAnswerUseCase(repo),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>.value(value: theme),
          BlocProvider<AiModelCubit>.value(value: model),
          BlocProvider<ChatBloc>.value(value: chat),
        ],
        child: ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ChatScreen(),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 2));
  return (repo, chat);
}

const _twoAnswers = ChatAnswer(
  conversation: [
    ChatMessage(text: _q1, isUser: true),
    ChatMessage(text: _a1, isUser: false),
    ChatMessage(text: _q2, isUser: true),
    ChatMessage(text: _a2, isUser: false),
  ],
  tokens: [],
);

Finder _sendButton() => find.widgetWithText(FilledButton, 'Send report');

Future<void> _openSheetFor(WidgetTester tester, int answerIndex) async {
  await tester.tap(find.byKey(_reportKey).at(answerIndex));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _settleSnackBar(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() {
    // The report must say which mode wrote the answer; these tests run in
    // the default (facts-only) build.
    expect(FeatureFlags.generativeAi, isFalse);
  });

  testWidgets('Report shows once per assistant answer, not on user messages', (
    tester,
  ) async {
    await _pumpChat(tester, _twoAnswers);

    expect(find.text(_q1), findsOneWidget);
    expect(find.text(_a2), findsOneWidget);
    // Two assistant answers, two user messages: exactly two Report actions.
    expect(find.byKey(_reportKey), findsNWidgets(2));
    expect(find.text('Copy'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byKey(_reportKey).first,
        matching: find.text('Report'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('no Report under an error bubble', (tester) async {
    await _pumpChat(
      tester,
      const ChatError(
        conversation: [
          ChatMessage(text: _q1, isUser: true),
          ChatMessage(text: _a1, isUser: false),
          ChatMessage(text: _q2, isUser: true),
          ChatMessage(text: _err, isUser: false),
        ],
        message: _err,
      ),
    );

    expect(find.text('Try again'), findsOneWidget);
    // Only the good answer (_a1) can be reported.
    expect(find.byKey(_reportKey), findsOneWidget);
  });

  testWidgets('no Report while the answer is still being prepared', (
    tester,
  ) async {
    await _pumpChat(
      tester,
      const ChatLoading([ChatMessage(text: _q1, isUser: true)]),
    );
    expect(find.byKey(_reportKey), findsNothing);
  });

  testWidgets('no Copy or Report under an answer that is still streaming', (
    tester,
  ) async {
    await _pumpChat(
      tester,
      const ChatAnswer(
        conversation: [
          ChatMessage(text: _q1, isUser: true),
          ChatMessage(text: _a1, isUser: false),
          ChatMessage(text: _q2, isUser: true),
        ],
        tokens: ['You spent ', '₹1,2'],
      ),
    );

    // The partial answer is on screen...
    expect(find.textContaining('You spent ₹1,2'), findsOneWidget);
    // ...but only the finished answer (_a1) has Copy and Report.
    expect(find.byKey(_reportKey), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
  });

  testWidgets('Copy and Report appear once the streamed answer is finished', (
    tester,
  ) async {
    final chat = await _pumpChatBloc(
      tester,
      const ChatAnswer(
        conversation: [ChatMessage(text: _q1, isUser: true)],
        tokens: ['You spent ', '₹4,2'],
      ),
    );
    expect(find.byKey(_reportKey), findsNothing);
    expect(find.text('Copy'), findsNothing);

    chat.emit(
      const ChatAnswer(
        conversation: [
          ChatMessage(text: _q1, isUser: true),
          ChatMessage(text: _a1, isUser: false),
        ],
        tokens: [],
      ),
    );
    await tester.pump(const Duration(seconds: 2));

    expect(find.text(_a1), findsOneWidget);
    expect(find.byKey(_reportKey), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
  });

  testWidgets('sheet shows the disclosure; Send is disabled until a reason', (
    tester,
  ) async {
    final repo = await _pumpChat(tester, _twoAnswers);
    await _openSheetFor(tester, 1);

    final disclosure = find.byKey(_disclosureKey);
    expect(disclosure, findsOneWidget);
    expect(
      tester.widget<Text>(disclosure).data,
      'Your question and this answer will be sent to the ExpenseFlow '
      'developer to review. Nothing else from your data is sent.',
    );
    expect(find.text('Wrong amounts or dates'), findsOneWidget);
    expect(find.text('Offensive or harmful'), findsOneWidget);
    expect(find.text('Gives financial, tax or medical advice'), findsOneWidget);
    expect(find.text('Something else'), findsOneWidget);

    expect(tester.widget<FilledButton>(_sendButton()).onPressed, isNull);
    // Tapping the disabled button sends nothing.
    await tester.tap(_sendButton(), warnIfMissed: false);
    await tester.pump();
    expect(repo.submitted, isEmpty);

    await tester.tap(find.text('Wrong amounts or dates'));
    await tester.pump();
    expect(tester.widget<FilledButton>(_sendButton()).onPressed, isNotNull);
  });

  testWidgets(
    'Send reports the last answer with its own question, then confirms',
    (tester) async {
      final repo = await _pumpChat(tester, _twoAnswers);
      await _openSheetFor(tester, 1);

      await tester.tap(find.text('Wrong amounts or dates'));
      await tester.pump();
      await tester.tap(_sendButton());
      await _settleSnackBar(tester);

      expect(repo.submitted, [
        const AiAnswerReport(
          question: _q2,
          answer: _a2,
          reason: AiReportReason.wrongFigures,
          generative: false,
        ),
      ]);
      expect(find.byKey(_disclosureKey), findsNothing);
      expect(find.text(_sent), findsOneWidget);
      expect(find.text(_failed), findsNothing);
    },
  );

  testWidgets('an earlier answer is reported with the question before it', (
    tester,
  ) async {
    final repo = await _pumpChat(tester, _twoAnswers);
    await _openSheetFor(tester, 0);

    await tester.tap(find.text('Offensive or harmful'));
    await tester.pump();
    await tester.tap(_sendButton());
    await _settleSnackBar(tester);

    expect(repo.submitted, [
      const AiAnswerReport(
        question: _q1,
        answer: _a1,
        reason: AiReportReason.offensive,
        generative: false,
      ),
    ]);
  });

  testWidgets('Cancel sends nothing and shows no snackbar', (tester) async {
    final repo = await _pumpChat(tester, _twoAnswers);
    await _openSheetFor(tester, 1);

    await tester.tap(find.text('Wrong amounts or dates'));
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await _settleSnackBar(tester);

    expect(find.byKey(_disclosureKey), findsNothing);
    expect(repo.submitted, isEmpty);
    expect(find.text(_sent), findsNothing);
    expect(find.text(_failed), findsNothing);
  });

  testWidgets('a failed report shows the failure message', (tester) async {
    final repo = await _pumpChat(tester, _twoAnswers, failing: true);
    await _openSheetFor(tester, 1);

    await tester.tap(find.text('Something else'));
    await tester.pump();
    await tester.tap(_sendButton());
    await _settleSnackBar(tester);

    expect(repo.submitted, hasLength(1));
    expect(repo.submitted.single.reason, AiReportReason.other);
    expect(find.text(_failed), findsOneWidget);
    expect(find.text(_sent), findsNothing);
  });
}
