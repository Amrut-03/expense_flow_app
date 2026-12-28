import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:expense_flow_app/core/error/failures.dart';
import 'package:expense_flow_app/features/auth/domain/entities/user_entity.dart';
import 'package:expense_flow_app/features/auth/domain/usecases/delete_account_usecase.dart';
import 'package:expense_flow_app/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:expense_flow_app/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:expense_flow_app/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:expense_flow_app/features/auth/domain/usecases/sign_in_with_google_usecase.dart';
import 'package:expense_flow_app/features/auth/domain/usecases/sign_out_usecase.dart';
import 'package:expense_flow_app/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:expense_flow_app/features/auth/domain/usecases/update_profile_usecase.dart';
import 'package:expense_flow_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';

const testUser = UserEntity(
  uid: 'uid-a',
  email: 'asha@example.com',
  displayName: 'Asha',
);

/// Records the passwords it was called with and returns [result]. Set
/// [gate] to hold the call open until the test completes it.
class FakeDeleteAccountUseCase extends Fake implements DeleteAccountUseCase {
  FakeDeleteAccountUseCase({this.needsPassword = true});

  @override
  bool needsPassword;

  Either<Failure, void> result = const Right(null);
  Completer<void>? gate;
  final passwords = <String?>[];

  @override
  Future<Either<Failure, void>> call({String? password}) async {
    passwords.add(password);
    if (gate != null) await gate!.future;
    return result;
  }
}

class _MockGetCurrentUser extends Mock implements GetCurrentUserUseCase {}

class _MockSignIn extends Mock implements SignInUseCase {}

class _MockSignUp extends Mock implements SignUpUseCase {}

class _MockGoogle extends Mock implements SignInWithGoogleUseCase {}

class _MockSignOut extends Mock implements SignOutUseCase {}

class _MockForgot extends Mock implements ForgotPasswordUseCase {}

class _MockUpdateProfile extends Mock implements UpdateProfileUseCase {}

/// An [AuthBloc] whose only real collaborator is [deleteAccount];
/// `CheckAuthStatus` resolves to [user] (signed out when null).
AuthBloc buildAuthBloc(
  DeleteAccountUseCase deleteAccount, {
  UserEntity? user = testUser,
}) {
  final current = _MockGetCurrentUser();
  when(current.call).thenAnswer((_) async => Right(user));
  return AuthBloc(
    getCurrentUserUseCase: current,
    signInUseCase: _MockSignIn(),
    signUpUseCase: _MockSignUp(),
    signInWithGoogleUseCase: _MockGoogle(),
    signOutUseCase: _MockSignOut(),
    forgotPasswordUseCase: _MockForgot(),
    updateProfileUseCase: _MockUpdateProfile(),
    deleteAccountUseCase: deleteAccount,
  );
}
