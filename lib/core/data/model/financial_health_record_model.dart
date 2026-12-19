import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';

/// Document `financial_health/{uid}/{uid}/{yyyy-MM}`: the evaluation of a month with the matrix
/// version it was calculated with. Scores use the x100 scale, except `score` (whole points).
class FinancialHealthRecordModel extends FinancialHealthRecordEntity {
  const FinancialHealthRecordModel({ required super.monthKey, required super.evaluation });

  factory FinancialHealthRecordModel.fromJson( Map<String, dynamic> json ) {
    // The level is the one of the matrix that evaluated the month: never derived again from the score.
    return FinancialHealthRecordModel(
      monthKey: json["month_key"] as String,
      evaluation: FinancialHealthEvaluationEntity(
        score: json["score"] as int?,
        level: FinancialHealthLevelEnum.fromKey(json["level"] as String?),
        isComplete: json["is_complete"] as bool,
        dataConfidence: json["data_confidence"] as int,
        netWorth: json["net_worth"] as int,
        coinAcronym: json["coin_acronym"] as String,
        evaluatedAt: DateTime.parse(json["evaluated_at"] as String),
        matrixVersion: json["matrix_version"] as int,
        pillars: ( json["pillars"] as List<dynamic> )
            .map((pillar) => _pillarFromJson(pillar as Map<String, dynamic>))
            .toList(),
      ),
    );
  }

  factory FinancialHealthRecordModel.fromEntity( FinancialHealthRecordEntity record ) {
    return FinancialHealthRecordModel(monthKey: record.monthKey, evaluation: record.evaluation);
  }

  Map<String, dynamic> toJson() {
    return {
      "month_key": monthKey,
      "score": evaluation.score,
      "level": evaluation.level?.key,
      "is_complete": evaluation.isComplete,
      "data_confidence": evaluation.dataConfidence,
      "net_worth": evaluation.netWorth,
      "coin_acronym": evaluation.coinAcronym,
      "evaluated_at": evaluation.evaluatedAt.toUtc().toIso8601String(),
      "matrix_version": evaluation.matrixVersion,
      "pillars": evaluation.pillars.map(_pillarToJson).toList(),
    };
  }

  static Map<String, dynamic> _pillarToJson( PillarResultEntity pillar ) {
    return {
      "pillar": pillar.pillar.key,
      "score": pillar.score,
      "weight": pillar.weight,
      "indicators": pillar.indicators.map((indicator) => {
        "indicator": indicator.indicator.key,
        "status": indicator.status.key,
        "score": indicator.score,
        "value": indicator.value,
        "weight": indicator.weight,
        "is_partial": indicator.isPartial,
      }).toList(),
    };
  }

  static PillarResultEntity _pillarFromJson( Map<String, dynamic> json ) {
    return PillarResultEntity(
      pillar: FinancialHealthPillarEnum.fromKey(json["pillar"] as String),
      score: json["score"] as int?,
      weight: json["weight"] as int,
      indicators: ( json["indicators"] as List<dynamic> ).map((value) {
        final indicator = value as Map<String, dynamic>;
        return IndicatorResultEntity(
          indicator: FinancialHealthIndicatorEnum.fromKey(indicator["indicator"] as String),
          status: IndicatorStatusEnum.fromKey(indicator["status"] as String),
          score: indicator["score"] as int?,
          value: indicator["value"] as int?,
          weight: indicator["weight"] as int,
          isPartial: indicator["is_partial"] as bool,
        );
      }).toList(),
    );
  }
}
