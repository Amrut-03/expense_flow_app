// AiModelBanner's download offer: it shows the real model size and, on
// mobile data, asks before starting the ~547 MB download.
//
// Uses the real AiModelCubit and PrepareAiModelUseCase over a fake
// GemmaManager (no native runtime, no network) and an injected
// mobile-data check.

import 'dart:async';

import 'package:expense_flow_app/core/theme/app_colors.dart';
import 'package:expense_flow_app/features/ai/domain/usecases/prepare_ai_model_usecase.dart';
import 'package:expense_flow_app/features/ai/presentation/cubit/ai_model_cubit.dart';
import 'package:expense_flow_app/features/ai/presentation/widgets/ai_model_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/ai_model_fakes.dart';

const _offer = 'Download the AI model';
const _question = "You're on mobile data.";

/// Pumps the banner over a cubit that has already found no model installed.
Future<(AiModelCubit, FakeGemmaManager)> _pumpBanner(
  WidgetTester tester, {
  required bool onMobileData,
  Completer<void>? installGate,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final gemma = FakeGemmaManager()..installGate = installGate;
  final cubit = AiModelCubit(
    PrepareAiModelUseCase(
      gemma: gemma,
      device: FakeRam(8000),
      isOnMobileData: () async => onMobileData,
    ),
  );
  addTearDown(cubit.close);
  await cubit.prepare();
  expect(cubit.state.phase, AiModelPhase.notInstalled);

  await tester.pumpWidget(
    BlocProvider<AiModelCubit>.value(
      value: cubit,
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => const MaterialApp(
          home: Scaffold(body: AiModelBanner(palette: NeuPalette.light)),
        ),
      ),
    ),
  );
  await tester.pump();
  return (cubit, gemma);
}

void main() {
  testWidgets('the offer shows the real size, 547 MB', (tester) async {
    await _pumpBanner(tester, onMobileData: false);

    expect(find.textContaining(_offer), findsOneWidget);
    expect(find.textContaining('547 MB'), findsOneWidget);
    expect(find.textContaining('550 MB'), findsNothing);
  });

  testWidgets('on mobile data, Download asks first', (tester) async {
    final (cubit, gemma) = await _pumpBanner(tester, onMobileData: true);

    await tester.tap(find.text('Download'));
    await tester.pump();

    expect(cubit.state.phase, AiModelPhase.confirmMobileData);
    expect(gemma.installCalls, 0);
    expect(find.textContaining(_question), findsOneWidget);
    expect(find.textContaining('547 MB'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
    expect(find.textContaining(_offer), findsNothing);
  });

  testWidgets('Not now goes back to the offer', (tester) async {
    final (cubit, gemma) = await _pumpBanner(tester, onMobileData: true);
    await tester.tap(find.text('Download'));
    await tester.pump();

    await tester.tap(find.text('Not now'));
    await tester.pump();

    expect(cubit.state.phase, AiModelPhase.notInstalled);
    expect(find.textContaining(_offer), findsOneWidget);
    expect(find.textContaining(_question), findsNothing);
    expect(gemma.installCalls, 0);
  });

  testWidgets('Download on the question starts the download', (tester) async {
    final gate = Completer<void>();
    final (cubit, gemma) = await _pumpBanner(
      tester,
      onMobileData: true,
      installGate: gate,
    );
    await tester.tap(find.text('Download'));
    await tester.pump();

    await tester.tap(find.text('Download'));
    await tester.pump();

    expect(gemma.installCalls, 1);
    expect(cubit.state.phase, AiModelPhase.downloading);
    expect(find.textContaining('Downloading AI model'), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(cubit.state.phase, AiModelPhase.ready);
  });

  testWidgets('on Wi-Fi, Download starts without asking', (tester) async {
    final gate = Completer<void>();
    final (cubit, gemma) = await _pumpBanner(
      tester,
      onMobileData: false,
      installGate: gate,
    );

    await tester.tap(find.text('Download'));
    await tester.pump();

    expect(gemma.installCalls, 1);
    expect(find.textContaining(_question), findsNothing);
    expect(find.textContaining('Downloading AI model'), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(cubit.state.phase, AiModelPhase.ready);
  });
}
