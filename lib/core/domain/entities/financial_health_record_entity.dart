import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';

/// Evaluation persisted for a budget month (`financial_health/{uid}/{uid}/{yyyy-MM}`).
///
/// Only the current month is overwritten; past months keep the evaluation (and the matrix
/// version) they were calculated with. Strengths, improvements and recommendations are not
/// persisted.
class FinancialHealthRecordEntity extends Equatable {
  /// Budget month (local), `yyyy-MM`.
  final String monthKey;
  final FinancialHealthEvaluationEntity evaluation;

  const FinancialHealthRecordEntity({ required this.monthKey, required this.evaluation });

  @override
  String toString() => "FinancialHealthRecordEntity($monthKey)";

  @override
  List<Object?> get props => [monthKey, evaluation];
}
