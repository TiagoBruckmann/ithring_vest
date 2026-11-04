import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/auth_repo.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/session.dart';

@injectable
class AuthUseCase {
  final AuthRepo _repo;
  AuthUseCase( this._repo );

  /// Restores the Firebase Auth session only when the user asked to be remembered.
  Future<Either<Failure, UserEntity>> verifyConnection() async {
    final isRememberMe = await Session.localStorage.getRememberLogin();
    if ( !isRememberMe ) {
      await _repo.logout();
      return left(UnauthorizedFailure("toast.error.user_unauthorized"));
    }

    return _repo.verifyConnection();
  }

  Future<Either<Failure, UserEntity>> registerUserWithEmail( UserEntity user, String password ) async {
    return _repo.registerUserWithEmail(user, password);
  }

  /// Only the e-mail is remembered; the session itself is kept by Firebase Auth.
  Future<Either<Failure, UserEntity>> loginWithEmail( String email, String password, bool isRememberMe ) async {
    await Session.localStorage.saveRememberLogin(isRememberMe);
    if ( isRememberMe ) {
      await Session.localStorage.saveLoginEmail(email);
    } else {
      await Session.localStorage.deleteLoginEmail();
    }

    return _repo.loginWithEmail(email, password);
  }

  Future<Either<Failure, UserEntity>> google() async {
    return _repo.google();
  }

  Future<Either<Failure, void>> forgotPassword( String email ) async {
    return _repo.forgotPassword(email);
  }

  Future<Either<Failure, void>> logout() async {
    final isRememberMe = await Session.localStorage.getRememberLogin();
    if ( !isRememberMe ) {
      await Session.localStorage.deleteLoginEmail();
    }

    return _repo.logout();
  }

}
