// DeleteAccountUseCase: the order of the steps is what keeps a deleted
// account from leaving data behind (or a live account losing its data).
//
// All collaborators are hand-written fakes that record into one shared call
// log, so the tests can assert the order across them.

import 'package:dartz/dartz.dart';
import 'package:expense_flow_app/core/error/failures.dart';
import 'package:expense_flow_app/core/network/network_info.dart';
import 'package:expense_flow_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:expense_flow_app/features/auth/domain/services/account_data_eraser.dart';
import 'package:expense_flow_app/features/auth/domain/usecases/delete_account_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

class _Log {
  final calls = <String>[];
}

class _FakeNetwork implements NetworkInfo {
  _FakeNetwork(this.log);
  final _Log log;
  bool connected = true;

  @override
  Future<bool> get isConnected async {
    log.calls.add('network');
    return connected;
  }
}

class _FakeAuth implements AuthRepository {
  _FakeAuth(this.log);
  final _Log log;

  bool password = true;
  Either<Failure, String> reauthResult = const Right('uid-a');
  Either<Failure, void> deleteResult = const Right(null);
  final passwords = <String?>[];

  @override
  bool get usesPassword => password;

  @override
  Future<Either<Failure, String>> reauthenticate({String? password}) async {
    log.calls.add('reauthenticate');
    passwords.add(password);
    return reauthResult;
  }

  @override
  Future<Either<Failure, void>> deleteCurrentUser() async {
    log.calls.add('deleteCurrentUser');
    return deleteResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} must not be called');
}

class _FakeCloud implements CloudAccountDataEraser {
  _FakeCloud(this.log);
  final _Log log;
  Object? error;
  final uids = <String>[];

  @override
  Future<void> eraseUserData(String uid) async {
    log.calls.add('cloud.erase');
    uids.add(uid);
    if (error != null) throw error!;
  }
}

class _FakeLocal implements LocalAccountDataEraser {
  _FakeLocal(this.log);
  final _Log log;

  /// Throws on these call numbers (1-based).
  final throwOn = <int>{};
  int calls = 0;

  @override
  Future<void> eraseAll() async {
    calls++;
    log.calls.add('local.erase');
    if (throwOn.contains(calls)) throw StateError('disk full');
  }
}

void main() {
  late _Log log;
  late _FakeNetwork network;
  late _FakeAuth auth;
  late _FakeCloud cloud;
  late _FakeLocal local;
  late DeleteAccountUseCase useCase;

  setUp(() {
    log = _Log();
    network = _FakeNetwork(log);
    auth = _FakeAuth(log);
    cloud = _FakeCloud(log);
    local = _FakeLocal(log);
    useCase = DeleteAccountUseCase(
      auth: auth,
      cloud: cloud,
      local: local,
      network: network,
    );
  });

  test(
    'happy path: reauth, wipe phone, erase cloud, delete, wipe again',
    () async {
      final result = await useCase(password: 'hunter2');

      expect(result, const Right<Failure, void>(null));
      expect(log.calls, [
        'network',
        'reauthenticate',
        'local.erase',
        'cloud.erase',
        'deleteCurrentUser',
        'local.erase',
      ]);
      expect(auth.passwords, ['hunter2']);
      expect(cloud.uids, ['uid-a'], reason: 'erases the reauthenticated uid');
    },
  );

  test('passes a null password through for Google accounts', () async {
    auth.password = false;
    final result = await useCase();

    expect(result.isRight(), isTrue);
    expect(auth.passwords, [null]);
  });

  test('offline: NetworkFailure and nothing else runs', () async {
    network.connected = false;

    final result = await useCase(password: 'x');

    expect(result.fold((f) => f, (_) => null), isA<NetworkFailure>());
    expect(log.calls, ['network']);
  });

  test('reauthentication failure is returned and nothing is erased', () async {
    const failure = ServerFailure('Incorrect password');
    auth.reauthResult = const Left(failure);

    final result = await useCase(password: 'wrong');

    expect(result, const Left<Failure, void>(failure));
    expect(log.calls, ['network', 'reauthenticate']);
    expect(local.calls, 0);
    expect(cloud.uids, isEmpty);
  });

  test('cloud erase throwing: ServerFailure, account NOT deleted', () async {
    cloud.error = Exception('permission-denied');

    final result = await useCase(password: 'x');

    expect(result.fold((f) => f, (_) => null), isA<ServerFailure>());
    expect(log.calls, [
      'network',
      'reauthenticate',
      'local.erase',
      'cloud.erase',
    ]);
    expect(log.calls, isNot(contains('deleteCurrentUser')));
  });

  test(
    'first local erase throwing: ServerFailure, cloud and account kept',
    () async {
      local.throwOn.add(1);

      final result = await useCase(password: 'x');

      expect(result.fold((f) => f, (_) => null), isA<ServerFailure>());
      expect(log.calls, ['network', 'reauthenticate', 'local.erase']);
    },
  );

  test('deleteCurrentUser failure is returned and no second wipe', () async {
    const failure = ServerFailure(
      'Please sign in again, then delete your account',
    );
    auth.deleteResult = const Left(failure);

    final result = await useCase(password: 'x');

    expect(result, const Left<Failure, void>(failure));
    expect(log.calls.last, 'deleteCurrentUser');
    expect(local.calls, 1);
  });

  test('second local erase throwing is swallowed: still Right', () async {
    local.throwOn.add(2);

    final result = await useCase(password: 'x');

    expect(result.isRight(), isTrue);
    expect(local.calls, 2);
    expect(log.calls.last, 'local.erase');
  });

  test('needsPassword mirrors auth.usesPassword', () {
    auth.password = true;
    expect(useCase.needsPassword, isTrue);
    auth.password = false;
    expect(useCase.needsPassword, isFalse);
  });
}
