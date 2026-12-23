import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/account_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/data/model/account_model.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class AccountRepo {
  Future<Either<Failure, List<AccountEntity>>> getUserAccounts( bool isBlockedFilter );
  Future<Either<Failure, AccountEntity>> createUserAccount( AccountEntity account, { Map<String, dynamic>? userStatus } );
  Future<Either<Failure, void>> updateUserAccount( AccountEntity account, { AccountEntity? original, List<Map<String, dynamic>> childrenToBlock = const [], List<Map<String, dynamic>> cardsToBlock = const [] } );
  Future<Either<Failure, void>> deleteUserAccount( String accountId );
}

@Injectable(as: AccountRepo)
class AccountRepoImpl implements AccountRepo {
  final AccountDataSource _dataSource;
  AccountRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, List<AccountEntity>>> getUserAccounts( bool isBlockedFilter ) async {
    try {
      final result = await _dataSource.getUserAccounts(isBlockedFilter);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, AccountEntity>> createUserAccount( AccountEntity account, { Map<String, dynamic>? userStatus } ) async {
    try {
      final accountModel = AccountModel.fromEntity(account);
      await _dataSource.createUserAccount(accountModel, userStatus: userStatus);
      return right(accountModel);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> updateUserAccount( AccountEntity account, { AccountEntity? original, List<Map<String, dynamic>> childrenToBlock = const [], List<Map<String, dynamic>> cardsToBlock = const [] } ) async {
    try {
      final accountModel = AccountModel.fromEntity(account);
      await _dataSource.updateUserAccount(accountModel, original: original, childrenToBlock: childrenToBlock, cardsToBlock: cardsToBlock);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> deleteUserAccount( String accountId ) async {
    try {
      await _dataSource.deleteUserAccount(accountId);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

}
