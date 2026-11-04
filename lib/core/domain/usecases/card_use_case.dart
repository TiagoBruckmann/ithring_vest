import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/card_repo.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

@injectable
class CardUseCase {
  final CardRepo _repo;
  CardUseCase( this._repo );

  Future<Either<Failure, List<CardEntity>>> getCards() async {
    return _repo.getCards();
  }

  /// The closing day must always be before the due day (product rule).
  Future<Either<Failure, CardEntity>> createCard( CardEntity card, { required UserEntity user }) async {
    if ( !isValidDates(card) ) {
      return left(BusinessRuleFailure("toast.error.invalid_dates"));
    }

    final isRegisterStep = user.stepMissing.trim() == StepMissingEnum.creditCard.name;
    return _repo.createCard(
      card,
      userStatus: isRegisterStep ? user.updStatusRegisterJson() : null,
    );
  }

  Future<Either<Failure, void>> updateCard( CardEntity card ) async {
    if ( !isValidDates(card) ) {
      return left(BusinessRuleFailure("toast.error.invalid_dates"));
    }

    return _repo.updateCard(card.updateAmountJson());
  }

  bool isValidDates( CardEntity card ) => card.closedDate < card.dueDate;

}
