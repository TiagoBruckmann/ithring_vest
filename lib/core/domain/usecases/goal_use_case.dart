import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/goal_repo.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';

/// Financial goals (docs/product-context.md, "Objetivos"). The accumulated value of a goal comes
/// from its linked account at runtime; it is never stored.
@injectable
class GoalUseCase {
  final GoalRepo _repo;
  final AppClock _clock;
  GoalUseCase( this._repo, this._clock );

  static const int nameMinLength = 3;
  static const int nameMaxLength = 50;

  Future<Either<Failure, List<GoalEntity>>> getGoals() async {
    return _repo.getGoals();
  }

  /// Returns the i18n key of the first problem of [goal], or null when it is valid. The linked
  /// account must be one of the [activeAccountIds].
  String? validate( GoalEntity goal, { required Iterable<String> activeAccountIds }) {
    final name = goal.name.trim();
    if ( name.length < nameMinLength || name.length > nameMaxLength ) {
      return "validations.invalid.goal_name";
    }

    if ( goal.targetAmount <= 0 || goal.targetAmount > CoinFormatter.maxAmountInCents ) {
      return "validations.invalid.goal_target";
    }

    if ( goal.monthlyContribution < 0 || goal.monthlyContribution > CoinFormatter.maxAmountInCents ) {
      return "validations.invalid.goal_contribution";
    }

    if ( !activeAccountIds.contains(goal.accountId) ) {
      return "validations.invalid.goal_account";
    }

    final deadline = goal.deadline;
    if ( deadline != null && !_isAfterToday(deadline) ) {
      return "validations.invalid.goal_deadline";
    }

    return null;
  }

  Future<Either<Failure, GoalEntity>> createGoal( GoalEntity goal, { required Iterable<String> activeAccountIds }) async {
    final error = validate(goal, activeAccountIds: activeAccountIds);
    if ( error != null ) {
      return left(BusinessRuleFailure(error));
    }

    return _repo.createGoal(goal.copyWith(name: goal.name.trim()), now: _clock.now());
  }

  /// The account and the currency of a goal are fixed after the creation, so the account is
  /// not validated again (it may have been deactivated since then).
  Future<Either<Failure, void>> updateGoal( GoalEntity goal ) async {
    final error = validate(goal, activeAccountIds: [goal.accountId]);
    if ( error != null ) {
      return left(BusinessRuleFailure(error));
    }

    return _repo.updateGoal(goal.copyWith(name: goal.name.trim()), now: _clock.now());
  }

  Future<Either<Failure, void>> deleteGoal( GoalEntity goal ) async {
    return _repo.deleteGoal(goal.id);
  }

  /// The deadline is a day (local): it must be after today.
  bool _isAfterToday( DateTime deadline ) {
    final now = _clock.now();
    final today = DateTime(now.year, now.month, now.day);
    final local = deadline.toLocal();
    return DateTime(local.year, local.month, local.day).isAfter(today);
  }
}
