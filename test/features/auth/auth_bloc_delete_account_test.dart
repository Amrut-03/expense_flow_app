// AuthBloc's DeleteAccountRequested: signed out on success; on failure the
// error is shown and the user stays signed in (Settings keeps the profile).

import 'package:dartz/dartz.dart';
import 'package:expense_flow_app/core/error/failures.dart';
import 'package:expense_flow_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:expense_flow_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:expense_flow_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/account_deletion_fakes.dart';

Future<AuthBloc> _signedIn(FakeDeleteAccountUseCase useCase) async {
  final bloc = buildAuthBloc(useCase);
  bloc.add(const CheckAuthStatus());
  await bloc.stream.firstWhere((s) => s is Authenticated);
  return bloc;
}

void main() {
  test('success: AuthLoading then Unauthenticated, password passed', () async {
    final useCase = FakeDeleteAccountUseCase();
    final bloc = await _signedIn(useCase);
    addTearDown(bloc.close);

    final states = <AuthState>[];
    final sub = bloc.stream.listen(states.add);
    bloc.add(const DeleteAccountRequested(password: 'p@ss wörd'));
    await bloc.stream.firstWhere((s) => s is Unauthenticated);
    await sub.cancel();

    expect(states, [const AuthLoading(), const Unauthenticated()]);
    expect(useCase.passwords, ['p@ss wörd']);
  });

  test('Google account: null password reaches the use case', () async {
    final useCase = FakeDeleteAccountUseCase(needsPassword: false);
    final bloc = await _signedIn(useCase);
    addTearDown(bloc.close);

    bloc.add(const DeleteAccountRequested());
    await bloc.stream.firstWhere((s) => s is Unauthenticated);

    expect(useCase.passwords, [null]);
  });

  test(
    'failure: AuthLoading, AuthError, then the previous Authenticated',
    () async {
      final useCase = FakeDeleteAccountUseCase()
        ..result = const Left(ServerFailure('Incorrect password'));
      final bloc = await _signedIn(useCase);
      addTearDown(bloc.close);

      final states = <AuthState>[];
      final sub = bloc.stream.listen(states.add);
      bloc.add(const DeleteAccountRequested(password: 'wrong'));
      await bloc.stream.firstWhere((s) => s is Authenticated);
      await sub.cancel();

      expect(states, [
        const AuthLoading(),
        const AuthError('Incorrect password'),
        const Authenticated(testUser),
      ]);
      expect(bloc.state, const Authenticated(testUser));
    },
  );

  test('failure when not Authenticated before: only AuthError', () async {
    final useCase = FakeDeleteAccountUseCase()
      ..result = const Left(NetworkFailure('offline'));
    final bloc = buildAuthBloc(useCase);
    addTearDown(bloc.close);

    final states = <AuthState>[];
    final sub = bloc.stream.listen(states.add);
    bloc.add(const DeleteAccountRequested(password: 'x'));
    await bloc.stream.firstWhere((s) => s is AuthError);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(states, [const AuthLoading(), const AuthError('offline')]);
  });
}
