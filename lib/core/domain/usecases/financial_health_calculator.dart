import 'dart:math' as math;

import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_input.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_insights.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_matrix.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';

/// Financial health engine (docs/financial-health-engine.md), pure and free of Flutter.
///
/// Scores use the x100 scale (10000 = 100 points) and percentages use basis points
/// (5000 = 50%), so weights, averages and money ratios stay in integer arithmetic (`BigInt`,
/// half-even). Only the income stability uses `double`, on a ratio that is not money.
abstract final class FinancialHealthCalculator {

  static const int _fullScore = 10000;
  static final BigInt _basisPoints = BigInt.from(10000);

  static FinancialHealthEvaluationEntity evaluate( FinancialHealthInput input, { required DateTime evaluatedAt, required String coinAcronym }) {
    final indicators = [
      emergencyReserve(input),
      reserveCoverage(input),
      incomeStability(input),
      expenseRatio(input),
      budgetCompliance(input),
      savingsRate(input),
      debtRatio(input),
      creditUtilization(input),
      highCostDebt(input),
      netWorthEvolution(input),
      investmentRate(input),
      diversification(input),
      goalProgress(input),
      longTermPlanning(input),
    ];

    final pillars = [
      for ( final pillar in FinancialHealthPillarEnum.values )
        pillarResult(pillar, indicators.where((indicator) => indicator.indicator.pillar == pillar).toList()),
    ];

    final score = overallScore(pillars);
    return FinancialHealthEvaluationEntity(
      score: score,
      level: ( score == null ) ? null : FinancialHealthLevelEnum.fromScore(score),
      isComplete: pillars.every((pillar) => !pillar.isPending),
      dataConfidence: dataConfidence(pillars),
      pillars: pillars,
      strengths: FinancialHealthInsights.strengths(indicators),
      improvements: FinancialHealthInsights.improvements(indicators),
      recommendations: FinancialHealthInsights.recommendations(indicators, input),
      netWorth: input.netWorth,
      coinAcronym: coinAcronym,
      evaluatedAt: evaluatedAt,
      matrixVersion: FinancialHealthMatrix.version,
    );
  }

  // ---------------------------------------------------------------- aggregation

  /// Weighted average of the calculated indicators; the weights of the others are redistributed
  /// among them. Null when no indicator was calculated (pending pillar).
  static PillarResultEntity pillarResult( FinancialHealthPillarEnum pillar, List<IndicatorResultEntity> indicators ) {
    return PillarResultEntity(
      pillar: pillar,
      weight: FinancialHealthMatrix.pillarWeights[pillar] ?? 0,
      indicators: indicators,
      score: _weightedAverage([
        for ( final indicator in indicators )
          if ( indicator.score case final int score when indicator.isCalculated ) ( score: score, weight: indicator.weight ),
      ]),
    );
  }

  /// Overall score in whole points (0–100): weighted average of the pillars with a score,
  /// rounded to the nearest integer. When a pillar is pending the result is partial (the
  /// evaluation is flagged as incomplete). Null when every pillar is pending.
  static int? overallScore( List<PillarResultEntity> pillars ) {
    final average = _weightedAverage([
      for ( final pillar in pillars )
        if ( pillar.score case final int score ) ( score: score, weight: pillar.weight ),
    ]);

    return ( average == null ) ? null : ( average + 50 ) ~/ 100;
  }

  /// Share of the matrix (pillar weight x indicator weight) that could be evaluated: calculated
  /// or not applicable indicators. In percent, truncated.
  static int dataConfidence( List<PillarResultEntity> pillars ) {
    int total = 0;
    int covered = 0;

    for ( final pillar in pillars ) {
      for ( final indicator in pillar.indicators ) {
        final weight = pillar.weight * indicator.weight;
        total += weight;
        if ( indicator.isCalculated || indicator.status == IndicatorStatusEnum.notApplicable ) {
          covered += weight;
        }
      }
    }

    return ( total == 0 ) ? 0 : covered * 100 ~/ total;
  }

  static int? _weightedAverage( List<({int score, int weight})> values ) {
    final totalWeight = values.fold<int>(0, (sum, value) => sum + value.weight);
    if ( totalWeight <= 0 ) {
      return null;
    }

    final sum = values.fold<int>(0, (total, value) => total + value.score * value.weight);
    return _clampScore(QuoteConverter.divideHalfEven(BigInt.from(sum), BigInt.from(totalWeight)).toInt());
  }

  // ---------------------------------------------------------------- security

  /// Progress of the reserve towards `reserveMonths x essential expenses`, capped at 100.
  static IndicatorResultEntity emergencyReserve( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.emergencyReserve;
    final reserve = input.reserveAmount;
    final essential = monthlyEssentialExpenses(input);
    if ( reserve == null || essential <= 0 || input.reserveMonths <= 0 ) {
      return _insufficient(indicator);
    }

    final progress = _basisPointsOf(math.max(reserve, 0), essential * input.reserveMonths);
    final value = math.min(progress, _fullScore);
    return _calculated(indicator, score: value, value: value);
  }

  /// Months of essential expenses the reserve covers, scored by linear interpolation.
  static IndicatorResultEntity reserveCoverage( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.reserveCoverage;
    final reserve = input.reserveAmount;
    final essential = monthlyEssentialExpenses(input);
    if ( reserve == null || essential <= 0 ) {
      return _insufficient(indicator);
    }

    return _calculated(
      indicator,
      score: coverageScore(math.max(reserve, 0), essential),
      value: _basisPointsOf(math.max(reserve, 0), essential) ~/ 100,
    );
  }

  /// Score (x100) of `reserve / essential` months: 0, 20, 40, 60, 75, 90 and 100 at 0 to 6 months,
  /// linear in between, 100 from 6 months on.
  static int coverageScore( int reserve, int essential ) {
    final scores = FinancialHealthMatrix.coverageScores;
    final months = reserve ~/ essential;
    if ( months >= scores.length - 1 ) {
      return _fullScore;
    }

    final start = scores[months] * 100;
    final step = ( scores[months + 1] - scores[months] ) * 100;
    final remainder = reserve - months * essential;
    return _clampScore(start + QuoteConverter.divideHalfEven(BigInt.from(step) * BigInt.from(remainder), BigInt.from(essential)).toInt());
  }

  /// Average essential expenses of the recent complete months with data, or the current month
  /// when there is no complete month yet.
  static int monthlyEssentialExpenses( FinancialHealthInput input ) {
    final months = _recentMonths(input).where((month) => month.hasData).toList();
    if ( months.isEmpty ) {
      return input.currentEssentialSpent;
    }

    final total = months.fold<int>(0, (sum, month) => sum + month.essentialSpent);
    return QuoteConverter.divideHalfEven(BigInt.from(total), BigInt.from(months.length)).toInt();
  }

  /// Coefficient of variation of the revenue of the last 6 complete months.
  static IndicatorResultEntity incomeStability( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.incomeStability;
    final months = _lastMonths(input, FinancialHealthMatrix.incomeStabilityMonths);
    if ( months == null ) {
      return _insufficient(indicator);
    }

    final revenues = months.map((month) => month.revenue).toList();
    final total = revenues.fold<int>(0, (sum, revenue) => sum + revenue);
    if ( total <= 0 ) {
      return _insufficient(indicator);
    }

    final mean = total / revenues.length;
    final variance = revenues.fold<double>(0, (sum, revenue) => sum + math.pow(revenue - mean, 2)) / revenues.length;
    final coefficient = ( math.sqrt(variance) / mean * _fullScore ).round();

    return _calculated(indicator, score: _lowerIsBetter(coefficient, FinancialHealthMatrix.incomeStabilityBands), value: coefficient);
  }

  // ---------------------------------------------------------------- control

  /// Expenses over revenue of the last 3 complete months (ratio of the sums). Transfers never
  /// reach it: the totals come from the categories.
  static IndicatorResultEntity expenseRatio( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.expenseRatio;
    final totals = _recentTotals(input);
    if ( totals == null || ( totals.revenue <= 0 && totals.expenses <= 0 ) ) {
      return _insufficient(indicator);
    }

    if ( totals.revenue <= 0 ) {
      return _calculated(indicator, score: 0, value: null, isPartial: totals.isPartial);
    }

    final ratio = _basisPointsOf(totals.expenses, totals.revenue);
    return _calculated(indicator, score: _lowerIsBetter(ratio, FinancialHealthMatrix.expenseRatioBands), value: ratio, isPartial: totals.isPartial);
  }

  /// Expense categories with a limit and expenses that stayed within the limit, in the last 3
  /// complete months.
  static IndicatorResultEntity budgetCompliance( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.budgetCompliance;
    final months = _lastMonths(input, FinancialHealthMatrix.recentMonths);
    if ( months == null ) {
      return _insufficient(indicator);
    }

    final withLimit = months.fold<int>(0, (sum, month) => sum + month.categoriesWithLimit);
    if ( withLimit <= 0 ) {
      return _insufficient(indicator);
    }

    final within = months.fold<int>(0, (sum, month) => sum + month.categoriesWithinLimit);
    final ratio = _basisPointsOf(math.min(within, withLimit), withLimit);
    return _calculated(indicator, score: _higherIsBetter(ratio, FinancialHealthMatrix.budgetComplianceBands), value: ratio);
  }

  /// `(revenue - expenses) / revenue` of the last 3 complete months; investments are not
  /// expenses.
  static IndicatorResultEntity savingsRate( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.savingsRate;
    final totals = _recentTotals(input);
    if ( totals == null || ( totals.revenue <= 0 && totals.expenses <= 0 ) ) {
      return _insufficient(indicator);
    }

    if ( totals.revenue <= 0 ) {
      return _calculated(indicator, score: 0, value: null, isPartial: totals.isPartial);
    }

    final rate = _basisPointsOf(totals.revenue - totals.expenses, totals.revenue);
    return _calculated(indicator, score: _higherIsBetter(rate, FinancialHealthMatrix.savingsRateBands), value: rate, isPartial: totals.isPartial);
  }

  // ---------------------------------------------------------------- credit

  /// Monthly debt installments over the revenue. Debts are liabilities (V2): without them in the
  /// app the indicator has no data.
  static IndicatorResultEntity debtRatio( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.debtRatio;
    final installments = input.monthlyDebtInstallments;
    final totals = _recentTotals(input);
    if ( installments == null || totals == null || totals.revenue <= 0 ) {
      return _insufficient(indicator);
    }

    final monthlyRevenue = QuoteConverter.divideHalfEven(BigInt.from(totals.revenue), BigInt.from(FinancialHealthMatrix.recentMonths)).toInt();
    if ( monthlyRevenue <= 0 ) {
      return _insufficient(indicator);
    }

    final ratio = _basisPointsOf(math.max(installments, 0), monthlyRevenue);
    return _calculated(indicator, score: _lowerIsBetter(ratio, FinancialHealthMatrix.debtRatioBands), value: ratio);
  }

  /// Spent over limit of the active credit cards; not applicable without a card (or limit).
  static IndicatorResultEntity creditUtilization( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.creditUtilization;
    final spent = input.cardsSpent;
    final limit = input.cardsLimit;
    if ( spent == null || limit == null ) {
      return _notApplicable(indicator);
    }

    if ( limit <= 0 ) {
      return ( input.isCreditPartial ) ? _insufficient(indicator) : _notApplicable(indicator);
    }

    final ratio = _basisPointsOf(math.max(spent, 0), limit);
    return _calculated(indicator, score: _lowerIsBetter(ratio, FinancialHealthMatrix.creditUtilizationBands), value: ratio, isPartial: input.isCreditPartial);
  }

  /// High-cost debts over all debts; 100 points without debts. Debts are liabilities (V2).
  static IndicatorResultEntity highCostDebt( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.highCostDebt;
    final highCost = input.highCostDebtBalance;
    final total = input.totalDebtBalance;
    if ( highCost == null || total == null ) {
      return _insufficient(indicator);
    }

    if ( total <= 0 ) {
      return _calculated(indicator, score: _fullScore, value: 0);
    }

    final ratio = math.min(_basisPointsOf(math.max(highCost, 0), total), _fullScore);
    return _calculated(indicator, score: _lowerIsBetter(ratio, FinancialHealthMatrix.highCostDebtBands), value: ratio);
  }

  // ---------------------------------------------------------------- wealth

  /// Net worth growth since the oldest evaluation between 3 and 6 months ago. Without a positive
  /// previous net worth there is no rule yet (docs/financial-health-engine.md §15).
  static IndicatorResultEntity netWorthEvolution( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.netWorthEvolution;
    final previous = input.previousNetWorth;
    if ( previous == null || previous <= 0 ) {
      return _insufficient(indicator);
    }

    final growth = _basisPointsOf(input.netWorth - previous, previous);
    return _calculated(indicator, score: _higherIsBetter(growth, FinancialHealthMatrix.netWorthEvolutionBands), value: growth, isPartial: input.isNetWorthPartial);
  }

  /// Net investments (purchases minus sales) over the revenue of the last 3 complete months.
  static IndicatorResultEntity investmentRate( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.investmentRate;
    final totals = _recentTotals(input);
    if ( totals == null || totals.revenue <= 0 ) {
      return _insufficient(indicator);
    }

    final rate = _basisPointsOf(math.max(totals.investments, 0), totals.revenue);
    return _calculated(indicator, score: _higherIsBetter(rate, FinancialHealthMatrix.investmentRateBands), value: rate, isPartial: totals.isPartial);
  }

  /// Number of asset classes of the active investment accounts with value; not applicable
  /// without investments.
  static IndicatorResultEntity diversification( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.diversification;
    final classes = input.assetClasses.length;
    if ( classes == 0 ) {
      return _notApplicable(indicator);
    }

    final scores = FinancialHealthMatrix.diversificationScores;
    final score = scores[math.min(classes, scores.length) - 1] * 100;
    return _calculated(indicator, score: score, value: classes * 100);
  }

  // ---------------------------------------------------------------- planning

  /// Progress of the goals (capped at 100 each), weighted by importance. Not applicable without
  /// goals; without data when no goal could be valued (currencies without quotation).
  static IndicatorResultEntity goalProgress( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.goalProgress;
    if ( input.goalsCount == 0 ) {
      return _notApplicable(indicator);
    }

    final valued = [
      for ( final goal in input.goals )
        if ( goal.target > 0 && goal.weight > 0 )
          ( score: math.min(_basisPointsOf(math.max(goal.accumulated, 0), goal.target), _fullScore), weight: goal.weight ),
    ];

    final score = _weightedAverage(valued);
    if ( score == null ) {
      return _insufficient(indicator);
    }

    return _calculated(indicator, score: score, value: score, isPartial: input.isGoalPartial);
  }

  /// 25 points for each criterion: goals registered, goals with a deadline, planned monthly
  /// contributions and releases in each of the last 3 complete months.
  static IndicatorResultEntity longTermPlanning( FinancialHealthInput input ) {
    const indicator = FinancialHealthIndicatorEnum.longTermPlanning;
    final recent = _lastMonths(input, FinancialHealthMatrix.recentMonths);

    // Without goals and without the history of the tracking criterion there is nothing to evaluate:
    // missing data must never become a low score (§5.1).
    if ( input.goalsCount == 0 && recent == null ) {
      return _insufficient(indicator);
    }

    final criteria = [
      input.goalsCount > 0,
      input.hasGoalWithDeadline,
      input.hasContributionGoal,
      recent != null && recent.every((month) => month.hasReleases),
    ];

    final score = criteria.where((criterion) => criterion).length * FinancialHealthMatrix.planningCriterionScore * 100;
    return _calculated(indicator, score: score, value: score);
  }

  // ---------------------------------------------------------------- helpers

  /// The last [count] complete months, all with data; null when the history is shorter.
  static List<MonthlySummaryEntity>? _lastMonths( FinancialHealthInput input, int count ) {
    final months = input.completedMonths;
    if ( months.length < count ) {
      return null;
    }

    final last = months.sublist(months.length - count);
    return last.every((month) => month.hasData) ? last : null;
  }

  static List<MonthlySummaryEntity> _recentMonths( FinancialHealthInput input ) {
    final months = input.completedMonths;
    final count = math.min(months.length, FinancialHealthMatrix.recentMonths);
    return months.sublist(months.length - count);
  }

  static ({int revenue, int expenses, int investments, bool isPartial})? _recentTotals( FinancialHealthInput input ) {
    final months = _lastMonths(input, FinancialHealthMatrix.recentMonths);
    if ( months == null ) {
      return null;
    }

    return (
      revenue: months.fold<int>(0, (sum, month) => sum + month.revenue),
      expenses: months.fold<int>(0, (sum, month) => sum + month.expenses),
      investments: months.fold<int>(0, (sum, month) => sum + month.investments),
      isPartial: months.any((month) => month.isPartial),
    );
  }

  /// `value / total` in basis points, half-even. [total] must be positive.
  static int _basisPointsOf( int value, int total ) {
    return QuoteConverter.divideHalfEven(BigInt.from(value) * _basisPoints, BigInt.from(total)).toInt();
  }

  static int _lowerIsBetter( int value, List<ScoreBand> bands ) {
    for ( final band in bands ) {
      if ( value <= band.threshold ) {
        return band.score * 100;
      }
    }

    return 0;
  }

  static int _higherIsBetter( int value, List<ScoreBand> bands ) {
    for ( final band in bands ) {
      if ( value >= band.threshold ) {
        return band.score * 100;
      }
    }

    return 0;
  }

  static int _clampScore( int score ) => score.clamp(0, _fullScore);

  static IndicatorResultEntity _calculated( FinancialHealthIndicatorEnum indicator, { required int score, required int? value, bool isPartial = false }) {
    return IndicatorResultEntity(
      indicator: indicator,
      status: IndicatorStatusEnum.calculated,
      weight: FinancialHealthMatrix.indicatorWeights[indicator] ?? 0,
      score: _clampScore(score),
      value: value,
      isPartial: isPartial,
    );
  }

  static IndicatorResultEntity _insufficient( FinancialHealthIndicatorEnum indicator ) {
    return IndicatorResultEntity(
      indicator: indicator,
      status: IndicatorStatusEnum.insufficientData,
      weight: FinancialHealthMatrix.indicatorWeights[indicator] ?? 0,
    );
  }

  static IndicatorResultEntity _notApplicable( FinancialHealthIndicatorEnum indicator ) {
    return IndicatorResultEntity(
      indicator: indicator,
      status: IndicatorStatusEnum.notApplicable,
      weight: FinancialHealthMatrix.indicatorWeights[indicator] ?? 0,
    );
  }

}
