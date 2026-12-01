import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/quote_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class QuoteRepo {
  Future<Either<Failure, Set<String>>> getAvailablePairs();
  Future<Either<Failure, List<ExchangeRateEntity>>> getLastRates( List<String> pairs );
  Future<Either<Failure, ExchangeRateEntity?>> getClosingRate( String pair, { required String startDate, required String endDate } );
}

@Injectable(as: QuoteRepo)
class QuoteRepoImpl implements QuoteRepo {
  final QuoteDataSource _dataSource;
  QuoteRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, Set<String>>> getAvailablePairs() async {
    try {
      final result = await _dataSource.getAvailablePairs();
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<ExchangeRateEntity>>> getLastRates( List<String> pairs ) async {
    try {
      final result = await _dataSource.getLastRates(pairs);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, ExchangeRateEntity?>> getClosingRate( String pair, { required String startDate, required String endDate } ) async {
    try {
      final result = await _dataSource.getClosingRate(pair, startDate: startDate, endDate: endDate);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }
}
