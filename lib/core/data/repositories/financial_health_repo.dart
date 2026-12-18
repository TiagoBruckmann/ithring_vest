import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/financial_health_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/data/model/financial_health_record_model.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class FinancialHealthRepo {
  Future<Either<Failure, List<FinancialHealthRecordEntity>>> getRecords({ required String fromMonthKey });
  Future<Either<Failure, void>> saveRecord( FinancialHealthRecordEntity record );
}

@Injectable(as: FinancialHealthRepo)
class FinancialHealthRepoImpl implements FinancialHealthRepo {
  final FinancialHealthDataSource _dataSource;
  FinancialHealthRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, List<FinancialHealthRecordEntity>>> getRecords({ required String fromMonthKey }) async {
    try {
      return right(await _dataSource.getRecords(fromMonthKey: fromMonthKey));
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> saveRecord( FinancialHealthRecordEntity record ) async {
    try {
      await _dataSource.saveRecord(FinancialHealthRecordModel.fromEntity(record));
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }
}
