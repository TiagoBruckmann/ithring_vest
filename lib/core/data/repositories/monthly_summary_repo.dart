import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/monthly_summary_local_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/data/model/monthly_summary_model.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class MonthlySummaryRepo {
  Future<Either<Failure, List<MonthlySummaryEntity>>> getSummaries();
  Future<Either<Failure, void>> saveSummaries( List<MonthlySummaryEntity> summaries );
  Future<Either<Failure, void>> deleteMonth( String monthKey );
  Future<Either<Failure, void>> clear();
}

@Injectable(as: MonthlySummaryRepo)
class MonthlySummaryRepoImpl implements MonthlySummaryRepo {
  final MonthlySummaryLocalDataSource _dataSource;
  MonthlySummaryRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, List<MonthlySummaryEntity>>> getSummaries() async {
    try {
      final result = await _dataSource.getSummaries();
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> saveSummaries( List<MonthlySummaryEntity> summaries ) async {
    try {
      await _dataSource.saveSummaries(summaries.map(MonthlySummaryModel.fromEntity).toList());
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> deleteMonth( String monthKey ) async {
    try {
      await _dataSource.deleteMonth(monthKey);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> clear() async {
    try {
      await _dataSource.clear();
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }
}
