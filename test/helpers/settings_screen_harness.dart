import 'dart:async';

import 'package:expense_flow_app/core/di/injection_container.dart';
import 'package:expense_flow_app/core/theme/app_colors.dart';
import 'package:expense_flow_app/core/theme/theme_cubit.dart';
import 'package:expense_flow_app/features/app_lock/presentation/cubit/app_lock_cubit.dart';
import 'package:expense_flow_app/features/auth/domain/usecases/delete_account_usecase.dart';
import 'package:expense_flow_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:expense_flow_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:expense_flow_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:expense_flow_app/features/currency/presentation/cubit/currency_cubit.dart';
import 'package:expense_flow_app/features/currency/presentation/cubit/currency_state.dart';
import 'package:expense_flow_app/features/settings/presentation/cubit/locale_cubit.dart';
import 'package:expense_flow_app/features/settings/presentation/screens/setting_screen.dart';
import 'package:expense_flow_app/features/sms_capture/presentation/cubit/sms_capture_cubit.dart';
import 'package:expense_flow_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'account_deletion_fakes.dart';

class _FakeThemeCubit extends Cubit<ThemeState> implements ThemeCubit {
  _FakeThemeCubit() : super(ThemeState(AppThemeMode.light, NeuPalette.light));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAppLockCubit extends Cubit<AppLockState> implements AppLockCubit {
  _FakeAppLockCubit()
    : super(const AppLockState(enabled: false, locked: false));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSmsCaptureCubit extends Cubit<SmsCaptureState>
    implements SmsCaptureCubit {
  _FakeSmsCaptureCubit()
    : super(const SmsCaptureState(supported: false, enabled: false));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCurrencyCubit extends Cubit<CurrencyState> implements CurrencyCubit {
  _FakeCurrencyCubit() : super(CurrencyState.initial());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocaleCubit extends Cubit<Locale> implements LocaleCubit {
  _FakeLocaleCubit() : super(const Locale('en'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final deleteTile = find.byKey(const Key('settings_deleteAccount'));
final deletePassword = find.byKey(const Key('settings_deleteAccountPassword'));
final deleteConfirm = find.byKey(const Key('settings_deleteAccountConfirm'));

/// Pumps [SettingScreen] at `/settings` (with a `/login` route showing
/// "login page"), signed in as [testUser], in English.
///
/// [useCase] drives a real [AuthBloc] and is registered in `sl` for the
/// sheet's needsPassword; it is unregistered when the test ends.
Future<AuthBloc> pumpSettingsScreen(
  WidgetTester tester,
  FakeDeleteAccountUseCase useCase,
) async {
  // 400 x 1600 logical: tall enough that the sheet fits with the test font.
  tester.view.physicalSize = const Size(1200, 4800);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  sl.registerSingleton<DeleteAccountUseCase>(useCase);
  addTearDown(() => sl.unregister<DeleteAccountUseCase>());

  final auth = buildAuthBloc(useCase);
  auth.add(const CheckAuthStatus());
  await tester.runAsync(
    () => auth.stream.firstWhere((s) => s is Authenticated),
  );

  final theme = _FakeThemeCubit();
  final appLock = _FakeAppLockCubit();
  final sms = _FakeSmsCaptureCubit();
  final currency = _FakeCurrencyCubit();
  final locale = _FakeLocaleCubit();
  addTearDown(() async {
    // A failed test may leave a gated deletion pending; Bloc.close() waits
    // for pending handlers, so it is released and not awaited.
    if (useCase.gate?.isCompleted == false) useCase.gate!.complete();
    unawaited(auth.close());
    for (final c in [theme, appLock, sms, currency, locale]) {
      await c.close();
    }
  });

  final router = GoRouter(
    initialLocation: '/settings',
    routes: [
      GoRoute(path: '/settings', builder: (_, _) => const SettingScreen()),
      GoRoute(
        path: '/login',
        builder: (_, _) => const Scaffold(body: Text('login page')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: auth),
        BlocProvider<ThemeCubit>.value(value: theme),
        BlocProvider<AppLockCubit>.value(value: appLock),
        BlocProvider<SmsCaptureCubit>.value(value: sms),
        BlocProvider<CurrencyCubit>.value(value: currency),
        BlocProvider<LocaleCubit>.value(value: locale),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

Future<void> openDeleteSheet(WidgetTester tester) async {
  await tester.ensureVisible(deleteTile);
  await tester.pumpAndSettle();
  await tester.tap(deleteTile);
  await tester.pumpAndSettle();
  expect(find.text('Delete your account?'), findsOneWidget);
}

/// Whether the settings content currently ignores taps.
bool settingsAbsorbing(WidgetTester tester) => tester
    .widget<AbsorbPointer>(
      find.ancestor(of: deleteTile, matching: find.byType(AbsorbPointer)).first,
    )
    .absorbing;

Finder get tileSpinner => find.descendant(
  of: deleteTile,
  matching: find.byType(CircularProgressIndicator),
);
