import 'package:dartz/dartz.dart';

import '../../../../core/error/error_formatter.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/logging/app_log_buffer.dart';
import '../../../../core/network/network_info.dart';
import '../repositories/auth_repository.dart';
import '../services/account_data_eraser.dart';

/// Deletes the signed-in user's account and their data, in an order that
/// never leaves data behind an account that's gone:
///
/// 1. Confirm it's them (password, or picking their Google account). This
///    also avoids Firebase's "requires recent login" on the final delete.
/// 2. Wipe this phone, so a sync can't upload the data again.
/// 3. Erase their cloud data.
/// 4. Delete the Firebase account, then wipe the phone once more in case a
///    sync wrote to it meanwhile.
///
/// A failure before step 4 leaves the account in place, so the user can
/// simply try again.
class DeleteAccountUseCase {
  DeleteAccountUseCase({
    required this.auth,
    required this.cloud,
    required this.local,
    required this.network,
  });

  final AuthRepository auth;
  final CloudAccountDataEraser cloud;
  final LocalAccountDataEraser local;
  final NetworkInfo network;

  /// Whether [call] needs the password (Google accounts confirm by picking
  /// their account instead).
  bool get needsPassword => auth.usesPassword;

  Future<Either<Failure, void>> call({String? password}) async {
    if (!await network.isConnected) {
      return const Left(
        NetworkFailure('Connect to the internet to delete your account.'),
      );
    }

    final confirmed = await auth.reauthenticate(password: password);
    final failure = confirmed.fold<Failure?>((f) => f, (_) => null);
    if (failure != null) return Left(failure);
    final uid = confirmed.getOrElse(() => '');

    try {
      await local.eraseAll();
      await cloud.eraseUserData(uid);
    } catch (e, st) {
      AppLogBuffer.instance.captureError('auth.deleteAccount.erase', e, st);
      return Left(ServerFailure(friendlyError(e)));
    }

    final deleted = await auth.deleteCurrentUser();
    if (deleted.isLeft()) return deleted;

    try {
      await local.eraseAll();
    } catch (e, st) {
      AppLogBuffer.instance.captureError('auth.deleteAccount.local', e, st);
    }
    return const Right(null);
  }
}
