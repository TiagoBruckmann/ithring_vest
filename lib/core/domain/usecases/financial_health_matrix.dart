import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';

/// One band of a score table: values up to (or from) [threshold] get [score] points.
/// Thresholds use basis points of a percentage (5000 = 50%).
typedef ScoreBand = ({int threshold, int score});

/// Versioned weights and score tables of the financial health evaluation
/// (docs/financial-health-engine.md §2–4).
///
/// Every change to a weight or a band is a new [version]: evaluations already persisted keep the
/// version they were calculated with and are never recalculated.
abstract final class FinancialHealthMatrix {

  static const int version = 1;

  /// Weight of each pillar in the overall score, in percent (sums 100).
  static const Map<FinancialHealthPillarEnum, int> pillarWeights = {
    FinancialHealthPillarEnum.security: 25,
    FinancialHealthPillarEnum.control: 25,
    FinancialHealthPillarEnum.credit: 20,
    FinancialHealthPillarEnum.wealth: 20,
    FinancialHealthPillarEnum.planning: 10,
  };

  /// Weight of each indicator inside its pillar, in percent (sums 100 per pillar).
  static const Map<FinancialHealthIndicatorEnum, int> indicatorWeights = {
    FinancialHealthIndicatorEnum.emergencyReserve: 40,
    FinancialHealthIndicatorEnum.reserveCoverage: 35,
    FinancialHealthIndicatorEnum.incomeStability: 25,
    FinancialHealthIndicatorEnum.expenseRatio: 40,
    FinancialHealthIndicatorEnum.budgetCompliance: 35,
    FinancialHealthIndicatorEnum.savingsRate: 25,
    FinancialHealthIndicatorEnum.debtRatio: 40,
    FinancialHealthIndicatorEnum.creditUtilization: 25,
    FinancialHealthIndicatorEnum.highCostDebt: 35,
    FinancialHealthIndicatorEnum.netWorthEvolution: 40,
    FinancialHealthIndicatorEnum.investmentRate: 35,
    FinancialHealthIndicatorEnum.diversification: 25,
    FinancialHealthIndicatorEnum.goalProgress: 60,
    FinancialHealthIndicatorEnum.longTermPlanning: 40,
  };

  /// Complete months needed by the indicators based on history.
  static const int incomeStabilityMonths = 6;
  static const int recentMonths = 3;

  /// Net worth evolution: the previous evaluation must be between 3 and 6 months old.
  static const int netWorthMinMonths = 3;
  static const int netWorthMaxMonths = 6;

  /// Reserve coverage: score at 0, 1, ..., 6 months (linear interpolation in between).
  static const List<int> coverageScores = [0, 20, 40, 60, 75, 90, 100];

  /// Diversification: score by number of classes (index 0 = 1 class; 5 or more = 100).
  static const List<int> diversificationScores = [20, 40, 60, 80, 100];

  // Lower is better: value <= threshold.

  static const List<ScoreBand> incomeStabilityBands = [
    (threshold: 500, score: 100), (threshold: 1000, score: 90), (threshold: 1500, score: 80), (threshold: 2000, score: 70),
    (threshold: 3000, score: 55), (threshold: 4000, score: 35), (threshold: 5000, score: 20),
  ];

  static const List<ScoreBand> expenseRatioBands = [
    (threshold: 5000, score: 100), (threshold: 6000, score: 90), (threshold: 7000, score: 75), (threshold: 8000, score: 55),
    (threshold: 9000, score: 30), (threshold: 10000, score: 10),
  ];

  static const List<ScoreBand> debtRatioBands = [
    (threshold: 1000, score: 100), (threshold: 2000, score: 90), (threshold: 3000, score: 75), (threshold: 4000, score: 55),
    (threshold: 5000, score: 30), (threshold: 6000, score: 15),
  ];

  static const List<ScoreBand> creditUtilizationBands = [
    (threshold: 1000, score: 100), (threshold: 2000, score: 95), (threshold: 3000, score: 85), (threshold: 4000, score: 70),
    (threshold: 5000, score: 55), (threshold: 6000, score: 40), (threshold: 7000, score: 25), (threshold: 8000, score: 15),
    (threshold: 9000, score: 5),
  ];

  static const List<ScoreBand> highCostDebtBands = [
    (threshold: 0, score: 100), (threshold: 500, score: 90), (threshold: 1000, score: 75), (threshold: 2000, score: 55),
    (threshold: 3000, score: 35), (threshold: 5000, score: 15),
  ];

  // Higher is better: value >= threshold.

  static const List<ScoreBand> budgetComplianceBands = [
    (threshold: 10000, score: 100), (threshold: 9000, score: 90), (threshold: 8000, score: 80), (threshold: 7000, score: 65),
    (threshold: 6000, score: 50), (threshold: 4000, score: 30), (threshold: 2000, score: 15),
  ];

  /// Between 0% and 1% the 0% band applies (10 points); negative gets 0.
  static const List<ScoreBand> savingsRateBands = [
    (threshold: 2000, score: 100), (threshold: 1500, score: 90), (threshold: 1000, score: 75), (threshold: 500, score: 50),
    (threshold: 100, score: 25), (threshold: 0, score: 10),
  ];

  /// Between -1% and 0% the "-1% to -5%" band applies (30 points).
  static const List<ScoreBand> netWorthEvolutionBands = [
    (threshold: 1500, score: 100), (threshold: 1000, score: 90), (threshold: 500, score: 80), (threshold: 200, score: 65),
    (threshold: 0, score: 50), (threshold: -500, score: 30), (threshold: -1000, score: 15),
  ];

  /// Below 1% the 0% band applies (0 points).
  static const List<ScoreBand> investmentRateBands = [
    (threshold: 2000, score: 100), (threshold: 1500, score: 90), (threshold: 1000, score: 75), (threshold: 500, score: 50),
    (threshold: 100, score: 25),
  ];

  /// Points of each long term planning criterion.
  static const int planningCriterionScore = 25;

  /// Indicators at or above this score (x100) are strengths; below [improvementScore] they need
  /// attention.
  static const int strengthScore = 8000;
  static const int improvementScore = 6000;
  static const int maxHighlights = 3;
}
