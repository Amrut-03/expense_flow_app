// Guards the chat screen in builds without the on-device model
// (FeatureFlags.generativeAi off, the default).
//
// The screen used to call AiModelCubit.prepare() on open and always showed
// AiModelBanner, which offers a ~550 MB model download. With the flag off it
// must do neither.
//
// The cubit and blocs are fakes; the real router and DI are not used.

import 'package:expense_flow_app/core/config/feature_flags.dart';
import 'package:expense_flow_app/core/theme/app_colors.dart';
import 'package:expense_flow_app/core/theme/theme_cubit.dart';
import 'package:expense_flow_app/features/ai/domain/entities/chat_turn.dart';
import 'package:expense_flow_app/features/ai/domain/usecases/ask_question_usecase.dart';
import 'package:expense_flow_app/features/ai/presentation/bloc/chat_bloc.dart';
import 'package:expense_flow_app/features/ai/presentation/cubit/ai_model_cubit.dart';
import 'package:expense_flow_app/features/ai/presentation/screens/chat_screen.dart';
import 'package:expense_flow_app/features/ai/presentation/widgets/ai_model_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

/// ThemeCubit without Hive or Firestore: always the light palette.
class _FakeThemeCubit extends Cubit<ThemeState> implements ThemeCubit {
  _FakeThemeCubit() : super(ThemeState(AppThemeMode.light, NeuPalette.light));

  @override
  Future<void> toggle(bool isDark) async {}
}

/// Starts in `notInstalled`, the phase in which the banner offers the
/// download, and counts calls that would touch the model.
class _SpyAiModelCubit extends Cubit<AiModelState> implements AiModelCubit {
  _SpyAiModelCubit()
    : super(const AiModelState(phase: AiModelPhase.notInstalled));

  int prepareCalls = 0;
  int downloadCalls = 0;

  @override
  Future<void> prepare() async => prepareCalls++;

  @override
  Future<void> download() async => downloadCalls++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAskQuestion extends Fake implements AskQuestionUseCase {
  @override
  Stream<String> call(
    String question, {
    int topK = AskQuestionUseCase.defaultTopK,
    double minScore = 0.0,
    List<ChatTurn> history = const [],
  }) => Stream.value('ok');
}

void main() {
  testWidgets('with the flag off: no model banner, no prepare()', (
    tester,
  ) async {
    expect(FeatureFlags.generativeAi, isFalse);

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final theme = _FakeThemeCubit();
    final model = _SpyAiModelCubit();
    final chat = ChatBloc(askQuestion: _FakeAskQuestion());
    addTearDown(theme.close);
    addTearDown(model.close);
    addTearDown(chat.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>.value(value: theme),
          BlocProvider<AiModelCubit>.value(value: model),
          BlocProvider<ChatBloc>.value(value: chat),
        ],
        child: ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => const MaterialApp(home: ChatScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));

    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.byType(AiModelBanner), findsNothing);
    expect(find.textContaining('Download the AI model'), findsNothing);
    expect(model.prepareCalls, 0);
    expect(model.downloadCalls, 0);
  });
}
