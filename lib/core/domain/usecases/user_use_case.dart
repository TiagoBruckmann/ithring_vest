import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/user_repo.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

@injectable
class UserUseCase {
  final UserRepo _repo;
  UserUseCase( this._repo );

  /// Concludes the register without creating a credit card.
  Future<Either<Failure, UserEntity>> finishRegister( UserEntity user ) async {
    final response = await _repo.updateUser(user.finishRegisterJson());
    return response.map((_) => user.copyWith(stepMissing: "", isRegisterFinished: true));
  }

  /// Saves the financial strategy of [user]: every group between 0% and 100% and the three adding
  /// up to 100% (product rule). The score and the analysis are recalculated from it in the app.
  Future<Either<Failure, UserEntity>> updateFinancialBalance( UserEntity user, UserFinancialBalanceEntity balance ) async {
    if ( !balance.isValid ) {
      return left(BusinessRuleFailure("toast.error.invalid_financial_strategy"));
    }

    final response = await _repo.updateUser(user.updFinancialBalanceJson(balance));
    return response.map((_) => user.copyWith(financialBalance: balance));
  }

  /// Replaces the main currency of [user] (identified by the ISO code). Only the user document
  /// changes: accounts, cards and categories keep their own currency.
  Future<Either<Failure, UserEntity>> updateMainCoin( UserEntity user, CoinEntity coin ) async {
    if ( coin.acronym == user.coinAcronym ) {
      return left(BusinessRuleFailure("toast.error.same_main_coin"));
    }

    final response = await _repo.updateUser(user.updCoinJson(coin));
    return response.map((_) => user.copyWith(coin: coin));
  }

}
