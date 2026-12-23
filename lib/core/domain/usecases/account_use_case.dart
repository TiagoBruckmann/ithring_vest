import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/account_repo.dart';
import 'package:ithring_vest/core/data/repositories/card_repo.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';

@injectable
class AccountUseCase {
  final AccountRepo _repo;
  final CardRepo _cardRepo;
  final AccountAggregator _aggregator;
  AccountUseCase( this._repo, this._cardRepo, this._aggregator );

  /// Returns the accounts already organized as father -> children, with runtime aggregators.
  Future<Either<Failure, List<AccountEntity>>> getUserAccounts({ bool isBlockedFilter = false }) async {
    final response = await _repo.getUserAccounts(isBlockedFilter);
    return response.map(_aggregator.buildHierarchy);
  }

  /// When the user is in the accounts register step, the step is advanced in the same write.
  Future<Either<Failure, AccountEntity>> createUserAccount( AccountEntity account, { required UserEntity user }) async {
    final isRegisterStep = user.stepMissing.trim() == StepMissingEnum.accounts.name;
    return _repo.createUserAccount(
      account,
      userStatus: isRegisterStep ? user.updStatusRegisterJson() : null,
    );
  }

  /// Deactivating an account also deactivates its active children in the same write. The
  /// operation is refused when the account or any of those children has an active card with a
  /// spent value; the other active cards are blocked in the same write. Reactivating an account
  /// never reactivates its children. Only what changed since [original] (the account as it was
  /// loaded) is written.
  Future<Either<Failure, void>> updateUserAccount( AccountEntity account, { AccountEntity? original } ) async {
    if ( account.father.trim() == account.id.trim() && account.id.trim().isNotEmpty ) {
      return left(BusinessRuleFailure("toast.error.account_father_itself"));
    }

    if ( !account.isBlocked ) {
      return _repo.updateUserAccount(account, original: original);
    }

    final activeChildren = account.allChildren.where((child) => !child.isBlocked).toList();
    final deactivatedIds = {
      account.id.trim(),
      for ( final child in activeChildren ) child.id.trim(),
    };

    final cardsResponse = await _cardRepo.getCards();
    switch ( cardsResponse ) {
      case Left(value: final failure):
        return left(failure);
      case Right(value: final cards):
        final linkedActiveCards = cards
            .where((card) => card.isActive && deactivatedIds.contains(card.accountId.trim()))
            .toList();

        if ( linkedActiveCards.any((card) => card.valueSpentInCents != 0) ) {
          return left(BusinessRuleFailure("toast.error.account_with_card_expense"));
        }

        return _repo.updateUserAccount(
          account,
          original: original,
          childrenToBlock: activeChildren.map((child) => child.blockJson()).toList(),
          cardsToBlock: linkedActiveCards.map((card) => card.blockJson()).toList(),
        );
    }
  }

  /// An account cannot be deleted while it has balance, children or linked credit cards.
  Future<Either<Failure, void>> deleteUserAccount( AccountEntity account ) async {
    if ( account.amountInCents != 0 ) {
      return left(BusinessRuleFailure("toast.error.account_with_balance"));
    }

    if ( account.hasChildren ) {
      return left(BusinessRuleFailure("toast.error.account_with_children"));
    }

    final cardsResponse = await _cardRepo.getCards();
    switch ( cardsResponse ) {
      case Left(value: final failure):
        return left(failure);
      case Right(value: final cards):
        final hasLinkedCards = cards.any((card) => card.accountId.trim() == account.id.trim());
        if ( hasLinkedCards ) {
          return left(BusinessRuleFailure("toast.error.account_with_cards"));
        }
    }

    return _repo.deleteUserAccount(account.id);
  }

}
