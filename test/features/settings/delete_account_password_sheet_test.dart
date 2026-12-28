// Settings -> Delete account on a password account: confirming sends the
// typed password, and closing the sheet must not touch the disposed
// password controller.
//
// Kept to one test in its own file: when the controller is used after
// dispose, the framework's element tree is left broken and every later
// test in the same file fails for unrelated reasons.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../../helpers/account_deletion_fakes.dart';
import '../../helpers/settings_screen_harness.dart';

void main() {
  testWidgets('confirm sends the typed password, and closing the sheet does '
      'not use a disposed controller', (tester) async {
    final useCase = FakeDeleteAccountUseCase(needsPassword: true)
      ..gate = Completer<void>();
    await pumpSettingsScreen(tester, useCase);
    await openDeleteSheet(tester);

    await tester.enterText(deletePassword, 'मेरा pass 123');
    await tester.tap(deleteConfirm);
    // The spinner never settles: pump the sheet's closing animation.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(useCase.passwords, ['मेरा pass 123']);
    expect(deleteConfirm, findsNothing, reason: 'sheet closed');
    expect(tester.takeException(), isNull);
  });
}
