import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';

/// Fixed evaluation moment of the financial health fixtures (UTC).
final DateTime healthEvaluatedAt = DateTime.utc(2026, 11, 19, 12);

/// BRL goal linked to the account [accountId] (minor units, value x 100).
GoalEntity buildGoal({
  String id = "goal",
  String name = "Trip",
  String accountId = "account",
  int targetAmount = 1000000,
  int monthlyContribution = 50000,
  GoalImportanceEnum importance = GoalImportanceEnum.medium,
  DateTime? deadline,
}) {
  return GoalEntity(
    id: id,
    name: name,
    accountId: accountId,
    targetAmount: targetAmount,
    monthlyContribution: monthlyContribution,
    importance: importance,
    deadline: deadline,
    coinAcronym: "BRL",
    coinSymbol: "R\$",
    thousandSeparator: ".",
    decimalSeparator: ",",
    decimalPlaces: 2,
  );
}

/// Calculated indicator with a x100 [score] and [value].
IndicatorResultEntity buildIndicator({
  FinancialHealthIndicatorEnum indicator = FinancialHealthIndicatorEnum.emergencyReserve,
  IndicatorStatusEnum status = IndicatorStatusEnum.calculated,
  int? score = 8000,
  int? value = 600,
  int weight = 40,
  bool isPartial = false,
}) {
  return IndicatorResultEntity(
    indicator: indicator,
    status: status,
    score: score,
    value: value,
    weight: weight,
    isPartial: isPartial,
  );
}

PillarResultEntity buildPillar({
  FinancialHealthPillarEnum pillar = FinancialHealthPillarEnum.security,
  int? score = 8000,
  int weight = 25,
  List<IndicatorResultEntity>? indicators,
}) {
  return PillarResultEntity(
    pillar: pillar,
    score: score,
    weight: weight,
    indicators: indicators ?? [buildIndicator()],
  );
}

/// BRL evaluation of [score] points (level derived from it; no level when null).
FinancialHealthEvaluationEntity buildEvaluation({
  int? score = 80,
  bool isComplete = true,
  int dataConfidence = 100,
  int netWorth = 1500000,
  int matrixVersion = 1,
  DateTime? evaluatedAt,
  List<PillarResultEntity>? pillars,
}) {
  return FinancialHealthEvaluationEntity(
    score: score,
    level: ( score == null ) ? null : FinancialHealthLevelEnum.fromScore(score),
    isComplete: isComplete,
    dataConfidence: dataConfidence,
    pillars: pillars ?? [buildPillar()],
    netWorth: netWorth,
    coinAcronym: "BRL",
    evaluatedAt: evaluatedAt ?? healthEvaluatedAt,
    matrixVersion: matrixVersion,
  );
}

FinancialHealthRecordEntity buildHealthRecord( String monthKey, { FinancialHealthEvaluationEntity? evaluation }) {
  return FinancialHealthRecordEntity(monthKey: monthKey, evaluation: evaluation ?? buildEvaluation());
}

/// Incomplete BRL evaluation (62 points, average) with the five pillars in every range used by the
/// screens: security high and partial, control medium, credit pending, wealth low and planning
/// with the criteria indicator (no value to show).
FinancialHealthEvaluationEntity buildFullEvaluation({
  List<FinancialHealthIndicatorEnum> strengths = const [FinancialHealthIndicatorEnum.emergencyReserve],
  List<FinancialHealthIndicatorEnum> improvements = const [FinancialHealthIndicatorEnum.diversification],
  List<String> recommendations = const ["first_contributions", "review_distribution"],
}) {
  return FinancialHealthEvaluationEntity(
    score: 62,
    level: FinancialHealthLevelEnum.average,
    isComplete: false,
    dataConfidence: 80,
    netWorth: 1500000,
    coinAcronym: "BRL",
    evaluatedAt: healthEvaluatedAt,
    matrixVersion: 1,
    strengths: strengths,
    improvements: improvements,
    recommendations: recommendations,
    pillars: [
      buildPillar(
        score: 8500,
        indicators: [
          buildIndicator(score: 9000, value: 9000),
          buildIndicator(indicator: FinancialHealthIndicatorEnum.reserveCoverage, score: 7000, value: 250, weight: 30),
          buildIndicator(indicator: FinancialHealthIndicatorEnum.incomeStability, status: IndicatorStatusEnum.insufficientData, score: null, value: null, weight: 30),
        ],
      ),
      buildPillar(
        pillar: FinancialHealthPillarEnum.control,
        score: 6000,
        indicators: [buildIndicator(indicator: FinancialHealthIndicatorEnum.expenseRatio, score: 6000, value: 7500)],
      ),
      buildPillar(
        pillar: FinancialHealthPillarEnum.credit,
        score: null,
        weight: 20,
        indicators: [buildIndicator(indicator: FinancialHealthIndicatorEnum.creditUtilization, status: IndicatorStatusEnum.notApplicable, score: null, value: null)],
      ),
      buildPillar(
        pillar: FinancialHealthPillarEnum.wealth,
        score: 3000,
        weight: 20,
        indicators: [
          buildIndicator(indicator: FinancialHealthIndicatorEnum.investmentRate, score: 2000, value: 0, isPartial: true),
          buildIndicator(indicator: FinancialHealthIndicatorEnum.diversification, score: 4000, value: 100),
        ],
      ),
      buildPillar(
        pillar: FinancialHealthPillarEnum.planning,
        score: 5000,
        weight: 10,
        indicators: [
          buildIndicator(indicator: FinancialHealthIndicatorEnum.goalProgress, score: 4000, value: 2500),
          buildIndicator(indicator: FinancialHealthIndicatorEnum.longTermPlanning, score: 6000, value: 6000),
        ],
      ),
    ],
  );
}
