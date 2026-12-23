import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/auth_repo.dart';
import 'package:ithring_vest/core/data/repositories/brokerage_note_repo.dart';
import 'package:ithring_vest/core/data/repositories/monthly_summary_repo.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/session.dart';

@injectable
class AuthUseCase {
  final AuthRepo _repo;
  final MonthlySummaryRepo _summaryRepo;
  final BrokerageNoteRepo _brokerageRepo;
  AuthUseCase( this._repo, this._summaryRepo, this._brokerageRepo );

  /// Restores the Firebase Auth session only when the user asked to be remembered.
  Future<Either<Failure, UserEntity>> verifyConnection() async {
    final isRememberMe = await Session.localStorage.getRememberLogin();
    if ( !isRememberMe ) {
      await _clearLocalData();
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

    // No financial value of the user is kept on the device after the logout.
    await _clearLocalData();
    return _repo.logout();
  }

  /// Deletes the account after confirming the [password]. Nothing of the user stays on the device.
  Future<Either<Failure, void>> deleteAccount( String password ) async {
    final response = await _repo.deleteAccount(password);
    if ( response.isLeft() ) {
      return response;
    }

    await _clearLocalData();
    await Session.localStorage.clearLoginData();
    return response;
  }

  /// Data of the user kept on the device: the analysis cache and the tickers of the brokerage notes.
  Future<void> _clearLocalData() async {
    await _summaryRepo.clear();
    await _brokerageRepo.clearTickers();
  }

}
