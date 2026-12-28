// Settings -> Delete account: the confirmation sheet, the password check,
// the event it sends and what the screen does while and after deleting.
//
// A real AuthBloc runs with a fake DeleteAccountUseCase (also registered in
// the service locator for the sheet's needsPassword). Other cubits are fakes
// that never touch Hive, Firestore or platform channels.
//
// Closing the sheet while it shows the password field is covered in
// delete_account_password_sheet_test.dart: that path currently throws and
// corrupts the widget tree for any later test in the same file.

import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:expense_flow_app/core/error/failures.dart';
import 'package:expense_flow_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/account_deletion_fakes.dart';
import '../../helpers/settings_screen_harness.dart';

const _googleNote = "To confirm, you'll be asked to pick your Google account.";

void main() {
  testWidgets('password account: field shown; empty password blocks submit', (
    tester,
  ) async {
    final useCase = FakeDeleteAccountUseCase(needsPassword: true);
    final auth = await pumpSettingsScreen(tester, useCase);
    await openDeleteSheet(tester);

    expect(deletePassword, findsOneWidget);
    expect(find.text(_googleNote), findsNothing);

    await tester.tap(deleteConfirm);
    await tester.pumpAndSettle();

    // Still open, showing the validation message, and nothing sent.
    expect(deleteConfirm, findsOneWidget);
    expect(find.text('Your password'), findsWidgets);
    expect(useCase.passwords, isEmpty);
    expect(auth.state, isA<Authenticated>());
    expect(settingsAbsorbing(tester), isFalse);
  });

  testWidgets('Google account: no password field; confirm sends null, '
      'blocks the screen while deleting, then shows success and /login', (
    tester,
  ) async {
    final useCase = FakeDeleteAccountUseCase(needsPassword: false)
      ..gate = Completer<void>();
    await pumpSettingsScreen(tester, useCase);
    await openDeleteSheet(tester);

    expect(deletePassword, findsNothing);
    expect(find.text(_googleNote), findsOneWidget);

    await tester.tap(deleteConfirm);
    // The spinner never settles: pump the sheet's closing animation.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(deleteConfirm, findsNothing, reason: 'sheet closed');
    expect(useCase.passwords, [null]);
    expect(settingsAbsorbing(tester), isTrue);
    expect(tileSpinner, findsOneWidget);

    useCase.gate!.complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('Your account was deleted.'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('login page'), findsOneWidget);
  });

  testWidgets('failure: error shown, screen usable again, still signed in', (
    tester,
  ) async {
    final useCase = FakeDeleteAccountUseCase(needsPassword: false)
      ..result = const Left(
        ServerFailure(
          'Account not deleted: Google '
          'sign-in was cancelled',
        ),
      );
    final auth = await pumpSettingsScreen(tester, useCase);
    await openDeleteSheet(tester);

    await tester.tap(deleteConfirm);
    await tester.pumpAndSettle();

    expect(
      find.text('Account not deleted: Google sign-in was cancelled'),
      findsOneWidget,
    );
    expect(settingsAbsorbing(tester), isFalse);
    expect(tileSpinner, findsNothing);
    expect(find.text('login page'), findsNothing);
    expect(auth.state, isA<Authenticated>());
  });

  testWidgets('cancel (Google account) sends nothing', (tester) async {
    final useCase = FakeDeleteAccountUseCase(needsPassword: false);
    await pumpSettingsScreen(tester, useCase);
    await openDeleteSheet(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(deleteConfirm, findsNothing);
    expect(useCase.passwords, isEmpty);
    expect(settingsAbsorbing(tester), isFalse);
  });
}
