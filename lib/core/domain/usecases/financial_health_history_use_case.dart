import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/financial_health_repo.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_matrix.dart';

/// History of the financial health evaluations (docs/financial-health-engine.md §9): one record
/// per budget month. Only the current month is written; past months keep the evaluation and the
/// matrix version they were calculated with.
@injectable
class FinancialHealthHistoryUseCase {
  final FinancialHealthRepo _repo;
  final AppClock _clock;
  FinancialHealthHistoryUseCase( this._repo, this._clock );

  String get currentMonthKey => ReleaseEntity.monthKeyOf(_clock.now());

  DateTime now() => _clock.now();

  /// Records of the current month and of the [FinancialHealthMatrix.netWorthMaxMonths] months
  /// before it (the progress chart and the net worth evolution), oldest first.
  Future<Either<Failure, List<FinancialHealthRecordEntity>>> getHistory() async {
    final now = _clock.now();
    final from = ReleaseEntity.monthKeyOf(DateTime(now.year, now.month - FinancialHealthMatrix.netWorthMaxMonths));
    return _repo.getRecords(fromMonthKey: from);
  }

  /// Saves [evaluation] as the record of the current month (overwriting it).
  Future<Either<Failure, FinancialHealthRecordEntity>> saveCurrentMonth( FinancialHealthEvaluationEntity evaluation ) async {
    final record = FinancialHealthRecordEntity(monthKey: currentMonthKey, evaluation: evaluation);
    final response = await _repo.saveRecord(record);
    return response.map(( _ ) => record);
  }
}
