import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';

/// Result of one financial health indicator.
///
/// [score] uses the x100 scale (10000 = 100 points) and exists only when the indicator was
/// [IndicatorStatusEnum.calculated]. [value] is the measured value behind the score, also x100
/// (a percentage like 8050 = 80.5%, the reserve coverage in months like 250 = 2.5 months or the
/// number of asset classes like 300 = 3), used by the recommendations and the detail screen.
class IndicatorResultEntity extends Equatable {
  final FinancialHealthIndicatorEnum indicator;
  final IndicatorStatusEnum status;
  final int? score;
  final int? value;

  /// Weight inside the pillar, in percent (e.g. 40).
  final int weight;

  /// True when some value in a currency without quotation was left out of the calculation.
  final bool isPartial;

  const IndicatorResultEntity({
    required this.indicator,
    required this.status,
    required this.weight,
    this.score,
    this.value,
    this.isPartial = false,
  });

  bool get isCalculated => status == IndicatorStatusEnum.calculated;

  @override
  String toString() => "IndicatorResultEntity(${indicator.key}, ${status.key}, $score)";

  @override
  List<Object?> get props => [indicator, status, score, value, weight, isPartial];
}
