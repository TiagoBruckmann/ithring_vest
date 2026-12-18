import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';

/// Financial health evaluation (docs/financial-health-engine.md §8), calculated in the app.
///
/// [score] is rounded to whole points (0–100) and is null when no pillar could be calculated.
/// When a pillar is pending the evaluation is incomplete: the score uses only the calculated
/// pillars and must be shown as partial. Texts are i18n keys, never sentences.
class FinancialHealthEvaluationEntity extends Equatable {
  final int? score;
  final FinancialHealthLevelEnum? level;
  final bool isComplete;

  /// Share of the indicators (by weight) that could be evaluated, in percent (0–100).
  final int dataConfidence;
  final List<PillarResultEntity> pillars;

  /// Indicators with a good result, best first.
  final List<FinancialHealthIndicatorEnum> strengths;

  /// Indicators that can improve, worst first.
  final List<FinancialHealthIndicatorEnum> improvements;

  /// Recommendation keys (`pages.financial_health.recommendation.<key>`), most relevant first.
  final List<String> recommendations;

  /// Net worth (minor units, in [coinAcronym]) used by the net worth evolution of the next
  /// evaluations; values in currencies without quotation are left out.
  final int netWorth;
  final String coinAcronym;
  final DateTime evaluatedAt;
  final int matrixVersion;

  const FinancialHealthEvaluationEntity({
    required this.score,
    required this.level,
    required this.isComplete,
    required this.dataConfidence,
    required this.pillars,
    required this.netWorth,
    required this.coinAcronym,
    required this.evaluatedAt,
    required this.matrixVersion,
    this.strengths = const [],
    this.improvements = const [],
    this.recommendations = const [],
  });

  bool get hasScore => score != null;

  @override
  String toString() => "FinancialHealthEvaluationEntity($score, v$matrixVersion)";

  @override
  List<Object?> get props => [score, level, isComplete, dataConfidence, pillars, strengths, improvements, recommendations, netWorth, coinAcronym, evaluatedAt, matrixVersion];
}
