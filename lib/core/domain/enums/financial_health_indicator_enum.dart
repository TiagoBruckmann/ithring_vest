import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';

/// The 14 indicators of the financial health evaluation and the pillar each one belongs to
/// (docs/financial-health-engine.md §4). Their weights live in `FinancialHealthMatrix`.
enum FinancialHealthIndicatorEnum {
  emergencyReserve("emergency_reserve", FinancialHealthPillarEnum.security),
  reserveCoverage("reserve_coverage", FinancialHealthPillarEnum.security),
  incomeStability("income_stability", FinancialHealthPillarEnum.security),
  expenseRatio("expense_ratio", FinancialHealthPillarEnum.control),
  budgetCompliance("budget_compliance", FinancialHealthPillarEnum.control),
  savingsRate("savings_rate", FinancialHealthPillarEnum.control),
  debtRatio("debt_ratio", FinancialHealthPillarEnum.credit),
  creditUtilization("credit_utilization", FinancialHealthPillarEnum.credit),
  highCostDebt("high_cost_debt", FinancialHealthPillarEnum.credit),
  netWorthEvolution("net_worth_evolution", FinancialHealthPillarEnum.wealth),
  investmentRate("investment_rate", FinancialHealthPillarEnum.wealth),
  diversification("diversification", FinancialHealthPillarEnum.wealth),
  goalProgress("goal_progress", FinancialHealthPillarEnum.planning),
  longTermPlanning("long_term_planning", FinancialHealthPillarEnum.planning);

  /// Value persisted in the history and used as i18n key suffix.
  final String key;
  final FinancialHealthPillarEnum pillar;

  const FinancialHealthIndicatorEnum( this.key, this.pillar );

  static FinancialHealthIndicatorEnum fromKey( String key ) {
    return FinancialHealthIndicatorEnum.values.firstWhere(
      (indicator) => indicator.key == key,
      orElse: () => throw FormatException("Unknown financial health indicator: $key"),
    );
  }
}
