import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/quote_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/domain/entities/crypto_price_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class QuoteRepo {
  Future<Either<Failure, List<ExchangeRateEntity>>> getExchangeRates( List<String> pairs );
  Future<Either<Failure, CryptoPriceEntity>> getCryptoPrice( String ticker, String coinAcronym );
  Future<Either<Failure, List<ExchangeRateEntity>>> getClosingRates( List<String> pairs, { required String startDate, required String endDate } );
}

@Injectable(as: QuoteRepo)
class QuoteRepoImpl implements QuoteRepo {
  final QuoteDataSource _dataSource;
  QuoteRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, List<ExchangeRateEntity>>> getExchangeRates( List<String> pairs ) async {
    try {
      final result = await _dataSource.getExchangeRates(pairs);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, CryptoPriceEntity>> getCryptoPrice( String ticker, String coinAcronym ) async {
    try {
      final result = await _dataSource.getCryptoPrice(ticker, coinAcronym);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<ExchangeRateEntity>>> getClosingRates( List<String> pairs, { required String startDate, required String endDate } ) async {
    try {
      final result = await _dataSource.getClosingRates(pairs, startDate: startDate, endDate: endDate);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }
}
