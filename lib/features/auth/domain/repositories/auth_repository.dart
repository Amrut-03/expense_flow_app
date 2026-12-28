import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserEntity?>> getCurrentUser();
  Future<Either<Failure, UserEntity>> signInWithEmail(
    String email,
    String password,
  );
  Future<Either<Failure, UserEntity>> signUpWithEmail(
    String email,
    String password,
  );
  Future<Either<Failure, UserEntity>> signInWithGoogle();
  Future<Either<Failure, void>> signOut();
  Future<Either<Failure, void>> forgotPassword(String email);
  Future<Either<Failure, UserEntity>> updateProfile(String displayName);

  /// Whether the signed-in user signs in with a password, so deleting the
  /// account asks for it (Google users pick their account again instead).
  bool get usesPassword;

  /// Confirms the signed-in user's identity again and returns their user ID.
  /// Pass [password] for password accounts.
  Future<Either<Failure, String>> reauthenticate({String? password});

  /// Deletes the signed-in Firebase account. Call [reauthenticate] first.
  Future<Either<Failure, void>> deleteCurrentUser();
}
