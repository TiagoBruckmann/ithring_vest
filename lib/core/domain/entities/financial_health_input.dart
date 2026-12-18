import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/enums/asset_class_enum.dart';

/// Progress of one goal for the calculation, with every value already in the goal currency
/// (minor units) and the importance weight (3, 2 or 1).
typedef GoalProgressInput = ({int accumulated, int target, int weight});

/// Raw data of the financial health evaluation, already converted to the user's currency.
///
/// Built by `FinancialHealthInputBuilder` from the stores; the calculator never reads entities
/// or quotations by itself. A null value means the data does not exist in the app (or could not
/// be converted) and the indicator becomes `insufficient_data`, never zero.
class FinancialHealthInput extends Equatable {
  /// The last complete months (before the current one), oldest first. A month without category
  /// documents (e.g. before the registration) has `categoriesCount == 0`.
  final List<MonthlySummaryEntity> completedMonths;

  /// Essential expenses of the current month, used when there is no complete month yet.
  final int currentEssentialSpent;

  /// Value of the emergency reserve (0 without a reserve account); null when it is in a currency
  /// without quotation.
  final int? reserveAmount;

  /// Months of essential expenses the reserve should cover (user setting, default 6).
  final int reserveMonths;

  /// Spent and limit of the active credit cards; null without an active card.
  final int? cardsSpent, cardsLimit;
  final bool isCreditPartial;

  /// Debts are liabilities (V2): null until the app records them.
  final int? monthlyDebtInstallments, highCostDebtBalance, totalDebtBalance;

  /// Classes of the active investment accounts with value.
  final Set<AssetClassEnum> assetClasses;

  final int netWorth;
  final bool isNetWorthPartial;

  /// Net worth of the oldest evaluation between 3 and 6 months ago; null when there is none.
  final int? previousNetWorth;

  /// Goals that could be valued (the ones in a currency without quotation are left out).
  final List<GoalProgressInput> goals;
  final int goalsCount;
  final bool isGoalPartial, hasGoalWithDeadline, hasGoalWithoutDeadline, hasContributionGoal;

  const FinancialHealthInput({
    required this.completedMonths,
    required this.reserveMonths,
    this.currentEssentialSpent = 0,
    this.reserveAmount = 0,
    this.cardsSpent,
    this.cardsLimit,
    this.isCreditPartial = false,
    this.monthlyDebtInstallments,
    this.highCostDebtBalance,
    this.totalDebtBalance,
    this.assetClasses = const {},
    this.netWorth = 0,
    this.isNetWorthPartial = false,
    this.previousNetWorth,
    this.goals = const [],
    this.goalsCount = 0,
    this.isGoalPartial = false,
    this.hasGoalWithDeadline = false,
    this.hasGoalWithoutDeadline = false,
    this.hasContributionGoal = false,
  });

  @override
  List<Object?> get props => [
    completedMonths, currentEssentialSpent, reserveAmount, reserveMonths, cardsSpent, cardsLimit, isCreditPartial,
    monthlyDebtInstallments, highCostDebtBalance, totalDebtBalance, assetClasses, netWorth, isNetWorthPartial,
    previousNetWorth, goals, goalsCount, isGoalPartial, hasGoalWithDeadline, hasGoalWithoutDeadline, hasContributionGoal,
  ];
}
