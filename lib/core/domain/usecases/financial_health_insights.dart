import 'package:ithring_vest/core/domain/entities/financial_health_input.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_matrix.dart';

/// Strengths, points to improve and recommendations of an evaluation
/// (docs/financial-health-engine.md §10). Only indicators backed by data produce them; the
/// texts are i18n keys and the tone is always constructive.
abstract final class FinancialHealthInsights {

  static const String buildReserve = "build_reserve";
  static const String reviewExpenses = "review_expenses";
  static const String expensesOverRevenue = "expenses_over_revenue";
  static const String reduceCardBalance = "reduce_card_balance";
  static const String payHighCostDebt = "pay_high_cost_debt";
  static const String firstContributions = "first_contributions";
  static const String reviewDistribution = "review_distribution";
  static const String setGoalDeadlines = "set_goal_deadlines";

  /// Calculated indicators with a good score, best first.
  static List<FinancialHealthIndicatorEnum> strengths( List<IndicatorResultEntity> indicators ) {
    final good = indicators.where((indicator) => ( indicator.score ?? -1 ) >= FinancialHealthMatrix.strengthScore && indicator.isCalculated).toList()
      ..sort((a, b) => ( b.score ?? 0 ).compareTo(a.score ?? 0));

    return good.take(FinancialHealthMatrix.maxHighlights).map((indicator) => indicator.indicator).toList();
  }

  /// Calculated indicators with a low score, worst first.
  static List<FinancialHealthIndicatorEnum> improvements( List<IndicatorResultEntity> indicators ) {
    final low = indicators.where((indicator) => indicator.isCalculated && ( indicator.score ?? 0 ) < FinancialHealthMatrix.improvementScore).toList()
      ..sort((a, b) => ( a.score ?? 0 ).compareTo(b.score ?? 0));

    return low.take(FinancialHealthMatrix.maxHighlights).map((indicator) => indicator.indicator).toList();
  }

  /// Recommendations whose condition is met, ordered by the score of the indicator behind them
  /// (lowest first).
  static List<String> recommendations( List<IndicatorResultEntity> indicators, FinancialHealthInput input ) {
    final byIndicator = { for ( final indicator in indicators ) indicator.indicator: indicator };

    IndicatorResultEntity? calculated( FinancialHealthIndicatorEnum indicator ) {
      final result = byIndicator[indicator];
      return ( result != null && result.isCalculated ) ? result : null;
    }

    final coverage = calculated(FinancialHealthIndicatorEnum.reserveCoverage);
    final expense = calculated(FinancialHealthIndicatorEnum.expenseRatio);
    final savings = calculated(FinancialHealthIndicatorEnum.savingsRate);
    final credit = calculated(FinancialHealthIndicatorEnum.creditUtilization);
    final highCost = calculated(FinancialHealthIndicatorEnum.highCostDebt);
    final investment = calculated(FinancialHealthIndicatorEnum.investmentRate);
    final diversification = byIndicator[FinancialHealthIndicatorEnum.diversification];
    final planning = calculated(FinancialHealthIndicatorEnum.longTermPlanning);

    final hasNoInvestments = diversification?.status == IndicatorStatusEnum.notApplicable;
    final List<({String key, int score})> found = [
      if ( coverage != null && ( coverage.value ?? 0 ) < 300 ) ( key: buildReserve, score: coverage.score ?? 0 ),
      if ( expense != null && _isOver(expense, 8000) ) ( key: reviewExpenses, score: expense.score ?? 0 ),
      if ( savings != null && _isNegative(savings) ) ( key: expensesOverRevenue, score: savings.score ?? 0 ),
      if ( credit != null && ( credit.value ?? 0 ) > 7000 ) ( key: reduceCardBalance, score: credit.score ?? 0 ),
      if ( highCost != null && ( highCost.value ?? 0 ) > 0 ) ( key: payHighCostDebt, score: highCost.score ?? 0 ),
      if ( hasNoInvestments || ( investment != null && ( investment.value ?? 0 ) <= 0 ) ) ( key: firstContributions, score: investment?.score ?? 0 ),
      if ( diversification != null && diversification.isCalculated && ( diversification.value ?? 0 ) <= 100 ) ( key: reviewDistribution, score: diversification.score ?? 0 ),
      if ( planning != null && input.hasGoalWithoutDeadline ) ( key: setGoalDeadlines, score: planning.score ?? 0 ),
    ];

    found.sort((a, b) => a.score.compareTo(b.score));
    return found.map((recommendation) => recommendation.key).toList();
  }

  /// A ratio without value (revenue zero with expenses) is above any limit.
  static bool _isOver( IndicatorResultEntity indicator, int limit ) {
    final value = indicator.value;
    return ( value == null ) ? true : value > limit;
  }

  static bool _isNegative( IndicatorResultEntity indicator ) {
    final value = indicator.value;
    return ( value == null ) ? true : value < 0;
  }

}
