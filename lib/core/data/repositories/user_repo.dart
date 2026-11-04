import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/user_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class UserRepo {
  Future<Either<Failure, void>> updateUser( Map<String, dynamic> json );
}

@Injectable(as: UserRepo)
class UserRepoImpl implements UserRepo {
  final UserDataSource _dataSource;
  UserRepoImpl(this._dataSource);

  @override
  Future<Either<Failure, void>> updateUser( Map<String, dynamic> json ) async {
    try {
      await _dataSource.updateUser(json);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }
}
