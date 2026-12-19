import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_input.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/enums/asset_class_enum.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_matrix.dart';

/// Builds the [FinancialHealthInput] from the user's data: every value is converted to the
/// user's currency (or to the goal currency) by the [QuoteSnapshot]; values without quotation
/// are left out and the related indicator is flagged as partial.
abstract final class FinancialHealthInputBuilder {

  static const AccountAggregator _aggregator = AccountAggregator();

  static FinancialHealthInput build({
    required String userCoinAcronym,
    required int reserveMonths,
    required String currentMonthKey,
    required List<AccountEntity> accounts,
    required List<CardEntity> cards,
    required List<GoalEntity> goals,
    required List<MonthlySummaryEntity> completedMonths,
    required int currentEssentialSpent,
    required List<FinancialHealthRecordEntity> history,
    QuoteSnapshot quotes = const QuoteSnapshot.empty(),
  }) {
    final flat = _aggregator.flatten(accounts);
    final reserve = _aggregator.findEmergencyReserve(accounts);
    final credit = _credit(cards, userCoinAcronym, quotes);
    final netWorth = _netWorth(flat, userCoinAcronym, quotes);
    final goalInputs = _goals(goals, flat, quotes);

    return FinancialHealthInput(
      completedMonths: completedMonths,
      currentEssentialSpent: currentEssentialSpent,
      reserveAmount: ( reserve == null ) ? 0 : quotes.convert(reserve.valueInCents, from: reserve.coinAcronym ?? "", to: userCoinAcronym),
      reserveMonths: reserveMonths,
      cardsSpent: credit?.spent,
      cardsLimit: credit?.limit,
      isCreditPartial: credit?.isPartial ?? false,
      assetClasses: flat
          .where((account) => account.isInvestmentAccount && account.valueInCents > 0)
          .map((account) => AssetClassEnum.fromTypeAccount(account.typeAccount))
          .whereType<AssetClassEnum>()
          .toSet(),
      netWorth: netWorth.amount,
      isNetWorthPartial: netWorth.isPartial,
      previousNetWorth: previousNetWorth(history, currentMonthKey: currentMonthKey, coinAcronym: userCoinAcronym),
      goals: goalInputs,
      goalsCount: goals.length,
      isGoalPartial: goalInputs.length < goals.length,
      hasGoalWithDeadline: goals.any((goal) => goal.hasDeadline),
      hasGoalWithoutDeadline: goals.any((goal) => !goal.hasDeadline),
      hasContributionGoal: goals.any((goal) => goal.hasMonthlyContribution),
    );
  }

  /// Net worth of the oldest evaluation (in the same currency) between 3 and 6 months before the
  /// current month.
  static int? previousNetWorth( List<FinancialHealthRecordEntity> history, { required String currentMonthKey, required String coinAcronym }) {
    final candidates = history.where((record) {
      final distance = monthsBetween(record.monthKey, currentMonthKey);
      return distance >= FinancialHealthMatrix.netWorthMinMonths
          && distance <= FinancialHealthMatrix.netWorthMaxMonths
          && record.evaluation.coinAcronym == coinAcronym;
    }).toList()
      ..sort((a, b) => a.monthKey.compareTo(b.monthKey));

    return candidates.isEmpty ? null : candidates.first.evaluation.netWorth;
  }

  /// Months from [from] to [to] (`yyyy-MM`); negative when [from] is after [to].
  static int monthsBetween( String from, String to ) {
    final start = _parseMonth(from);
    final end = _parseMonth(to);
    return ( end.year - start.year ) * 12 + end.month - start.month;
  }

  static ({int year, int month}) _parseMonth( String monthKey ) {
    final parts = monthKey.split("-");
    return ( year: int.parse(parts.first), month: int.parse(parts.last) );
  }

  static ({int spent, int limit, bool isPartial})? _credit( List<CardEntity> cards, String userCoinAcronym, QuoteSnapshot quotes ) {
    final active = cards.where((card) => card.isActive).toList();
    if ( active.isEmpty ) {
      return null;
    }

    int spent = 0;
    int limit = 0;
    bool isPartial = false;
    for ( final card in active ) {
      final cardSpent = quotes.convert(card.valueSpentInCents, from: card.coinAcronym, to: userCoinAcronym);
      final cardLimit = quotes.convert(card.valueLimitInCents, from: card.coinAcronym, to: userCoinAcronym);
      if ( cardSpent == null || cardLimit == null ) {
        isPartial = true;
        continue;
      }

      spent += cardSpent;
      limit += cardLimit;
    }

    return ( spent: spent, limit: limit, isPartial: isPartial );
  }

  static ({int amount, bool isPartial}) _netWorth( List<AccountEntity> accounts, String userCoinAcronym, QuoteSnapshot quotes ) {
    int amount = 0;
    bool isPartial = false;
    for ( final account in accounts ) {
      final value = quotes.convert(account.valueInCents, from: account.coinAcronym ?? "", to: userCoinAcronym);
      if ( value == null ) {
        isPartial = true;
        continue;
      }

      amount += value;
    }

    return ( amount: amount, isPartial: isPartial );
  }

  /// Goals valued by the linked account (with its children when it is a father), converted to
  /// the goal currency. Goals whose account is not active or has no quotation are left out.
  static List<GoalProgressInput> _goals( List<GoalEntity> goals, List<AccountEntity> accounts, QuoteSnapshot quotes ) {
    return [
      for ( final goal in goals )
        if ( goalAccumulated(goal, accounts, quotes: quotes) case final int accumulated )
          ( accumulated: accumulated, target: goal.targetAmount, weight: goal.importance.weight ),
    ];
  }

  /// Accumulated value of [goal] (minor units, goal currency): the value of the linked account
  /// among the active [accounts] (flat list), with its children when it is a father. Null when the
  /// account is not active or has no quotation to the goal currency.
  static int? goalAccumulated( GoalEntity goal, List<AccountEntity> accounts, { QuoteSnapshot quotes = const QuoteSnapshot.empty() }) {
    final account = accounts.where((item) => item.id == goal.accountId).firstOrNull;
    if ( account == null ) {
      return null;
    }

    final value = account.allChildren.isEmpty ? account.valueInCents : account.totalAmount;
    return quotes.convert(value, from: account.coinAcronym ?? "", to: goal.coinAcronym);
  }

  /// Progress of [accumulated] towards the target of [goal], in basis points capped at 10000.
  static int goalProgress( GoalEntity goal, int accumulated ) {
    if ( goal.targetAmount <= 0 || accumulated <= 0 ) {
      return 0;
    }

    final progress = accumulated * 10000 ~/ goal.targetAmount;
    return ( progress > 10000 ) ? 10000 : progress;
  }

}
