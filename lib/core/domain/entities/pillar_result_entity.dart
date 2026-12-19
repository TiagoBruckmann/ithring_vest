import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';

/// Result of one financial health pillar: the weighted average of its calculated indicators
/// ([score], x100 scale), or null when none of them could be calculated (pending pillar).
class PillarResultEntity extends Equatable {
  final FinancialHealthPillarEnum pillar;
  final int? score;

  /// Weight of the pillar in the overall score, in percent (e.g. 25).
  final int weight;
  final List<IndicatorResultEntity> indicators;

  const PillarResultEntity({
    required this.pillar,
    required this.weight,
    required this.indicators,
    this.score,
  });

  bool get isPending => score == null;

  /// True when some indicator lacks data (or failed): the score uses only part of the pillar.
  bool get isPartial => indicators.any((indicator) => indicator.status == IndicatorStatusEnum.insufficientData || indicator.status == IndicatorStatusEnum.error);

  /// Score rounded to whole points (0–100), or null when pending.
  int? get points {
    final value = score;
    return ( value == null ) ? null : ( value + 50 ) ~/ 100;
  }

  @override
  String toString() => "PillarResultEntity(${pillar.key}, $score)";

  @override
  List<Object?> get props => [pillar, score, weight, indicators];
}
