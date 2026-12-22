import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/auth_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/data/model/user_model.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class AuthRepo {
  Future<Either<Failure, UserEntity>> verifyConnection();
  Future<Either<Failure, UserEntity>> registerUserWithEmail( UserEntity user, String password );
  Future<Either<Failure, UserEntity>> loginWithEmail( String email, String password );
  Future<Either<Failure, UserEntity>> google();
  Future<Either<Failure, void>> forgotPassword( String email );
  Future<Either<Failure, void>> logout();
  Future<Either<Failure, void>> deleteAccount( String password );
}

@Injectable(as: AuthRepo)
class AuthRepoImpl implements AuthRepo {
  final AuthDataSource _dataSource;
  AuthRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, UserEntity>> verifyConnection() async {
    try {
      final result = await _dataSource.verifyConnection();
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> registerUserWithEmail( UserEntity user, String password ) async {
    try {
      final result = await _dataSource.registerUserWithEmail(UserModel.fromEntity(user), password);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> loginWithEmail( String email, String password ) async {
    try {
      final result = await _dataSource.loginWithEmail(email, password);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  /// Google Sign-In is not available yet (needs the `google_sign_in` dependency).
  @override
  Future<Either<Failure, UserEntity>> google() async {
    return left(GeneralFailure("toast.error.not_available"));
  }

  @override
  Future<Either<Failure, void>> forgotPassword( String email ) async {
    try {
      await _dataSource.forgotPassword(email);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await _dataSource.logout();
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> deleteAccount( String password ) async {
    try {
      await _dataSource.deleteAccount(password);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

}
