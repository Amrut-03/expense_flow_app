// AuthRepositoryImpl.reauthenticate / deleteCurrentUser turn Firebase and
// Google sign-in errors into messages the delete sheet can show.

import 'package:dartz/dartz.dart';
import 'package:expense_flow_app/core/error/failures.dart';
import 'package:expense_flow_app/features/auth/data/datasources/auth_datasource_impl.dart';
import 'package:expense_flow_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

class _FakeDataSource extends Fake implements AuthDataSource {
  bool password = true;
  Object? reauthError;
  Object? deleteError;
  final passwords = <String?>[];

  @override
  bool get usesPassword => password;

  @override
  Future<String> reauthenticate({String? password}) async {
    passwords.add(password);
    if (reauthError != null) throw reauthError!;
    return 'uid-a';
  }

  @override
  Future<void> deleteCurrentUser() async {
    if (deleteError != null) throw deleteError!;
  }
}

String? _message(Either<Failure, Object?> r) =>
    r.fold((f) => f.message, (_) => null);

void main() {
  late _FakeDataSource source;
  late AuthRepositoryImpl repo;

  setUp(() {
    source = _FakeDataSource();
    repo = AuthRepositoryImpl(remoteDataSource: source);
  });

  test('usesPassword is the data source value', () {
    source.password = false;
    expect(repo.usesPassword, isFalse);
    source.password = true;
    expect(repo.usesPassword, isTrue);
  });

  test('reauthenticate returns the uid and passes the password', () async {
    final result = await repo.reauthenticate(password: 'pw');
    expect(result, const Right<Failure, String>('uid-a'));
    expect(source.passwords, ['pw']);
  });

  final cases = {
    'missing-password': 'Enter your password',
    'invalid-credential': 'Incorrect password',
    'user-mismatch': 'Pick the Google account you signed in with',
    'requires-recent-login': 'Please sign in again, then delete your account',
  };
  for (final entry in cases.entries) {
    test('reauthenticate maps ${entry.key}', () async {
      source.reauthError = fb.FirebaseAuthException(code: entry.key);
      final result = await repo.reauthenticate(password: 'x');
      expect(result.fold((f) => f, (_) => null), isA<ServerFailure>());
      expect(_message(result), entry.value);
    });
  }

  test('reauthenticate: Google picker cancelled', () async {
    source.password = false;
    source.reauthError = const GoogleSignInException(
      code: GoogleSignInExceptionCode.canceled,
    );
    final result = await repo.reauthenticate();
    expect(
      _message(result),
      'Account not deleted: Google sign-in was cancelled',
    );
  });

  test('reauthenticate: unknown error does not leak internals', () async {
    source.reauthError = StateError('_InternalLinkedHashMap secret');
    final result = await repo.reauthenticate(password: 'x');
    expect(result.isLeft(), isTrue);
    expect(_message(result), isNot(contains('_Internal')));
  });

  test('deleteCurrentUser: success and requires-recent-login', () async {
    expect((await repo.deleteCurrentUser()).isRight(), isTrue);

    source.deleteError = fb.FirebaseAuthException(
      code: 'requires-recent-login',
    );
    expect(
      _message(await repo.deleteCurrentUser()),
      'Please sign in again, then delete your account',
    );
  });
}
