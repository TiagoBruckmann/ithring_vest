import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:ithring_vest/core/data/repositories/quote_repo.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/crypto_price_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_request.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

/// Quotations (Brapi) used to convert currencies and value crypto accounts.
@injectable
class QuoteUseCase {
  final QuoteRepo _repo;
  QuoteUseCase( this._repo );

  /// Quotations needed by [accounts] (fathers and children, flat) and [categories]:
  /// - every currency other than the user's, to the user's currency (patrimony, health);
  /// - a child in another currency, to its father's currency (aggregator);
  /// - every crypto account, its ticker in the account currency.
  QuoteRequest requiredQuotes({
    required List<AccountEntity> accounts,
    required List<CategoryEntity> categories,
    required String userCoinAcronym,
  }) {
    final userCoin = userCoinAcronym.trim();
    final Set<String> currencyPairs = {};
    final Set<({String ticker, String coinAcronym})> cryptoPairs = {};
    final coinById = { for ( final account in accounts ) account.id.trim(): ( account.coinAcronym ?? "" ).trim() };

    void addPair( String from, String to ) {
      if ( from.isNotEmpty && to.isNotEmpty && from != to ) {
        currencyPairs.add(ExchangeRateEntity.pairOf(from, to));
      }
    }

    for ( final account in accounts ) {
      final coin = ( account.coinAcronym ?? "" ).trim();
      addPair(coin, userCoin);

      final fatherCoin = coinById[account.father.trim()];
      if ( account.isChild && fatherCoin != null ) {
        addPair(coin, fatherCoin);
      }

      final ticker = ( account.cryptoTicker ?? "" ).trim();
      if ( ticker.isNotEmpty && coin.isNotEmpty ) {
        cryptoPairs.add(( ticker: ticker, coinAcronym: coin ));
      }
    }

    for ( final category in categories.where((category) => category.hasOwnCoin) ) {
      addPair(( category.coinAcronym ?? "" ).trim(), userCoin);
    }

    return QuoteRequest(currencyPairs: currencyPairs, cryptoPairs: cryptoPairs);
  }

  /// Fetches every quotation of [request]. What was fetched is kept even when another part
  /// failed; it fails only when nothing could be fetched.
  Future<Either<Failure, QuoteSnapshot>> getQuotes( QuoteRequest request, { required DateTime now } ) async {
    if ( request.isEmpty ) {
      return right(const QuoteSnapshot.empty());
    }

    final ratesFuture = ( request.currencyPairs.isEmpty )
        ? Future.value(right<Failure, List<ExchangeRateEntity>>(const []))
        : _repo.getExchangeRates(request.currencyPairs.toList());
    final pricesFuture = Future.wait(
      request.cryptoPairs.map((pair) => _repo.getCryptoPrice(pair.ticker, pair.coinAcronym)),
    );

    final ratesResponse = await ratesFuture;
    final pricesResponses = await pricesFuture;

    Failure? failure;
    final rates = ratesResponse.fold(( error ) {
      failure = error;
      return const <ExchangeRateEntity>[];
    }, ( rates ) => rates);

    final List<CryptoPriceEntity> prices = [];
    for ( final response in pricesResponses ) {
      response.fold(( error ) => failure ??= error, prices.add);
    }

    final error = failure;
    if ( rates.isEmpty && prices.isEmpty && error != null ) {
      return left(error);
    }

    return right(QuoteSnapshot(rates: rates, cryptoPrices: prices, updatedAt: now.toUtc()));
  }

  /// Closing rates of [pairs] in the budget month [monthKey] (`yyyy-MM`): the last business day
  /// with a quotation in that month.
  Future<Either<Failure, List<ExchangeRateEntity>>> getMonthClosingRates( List<String> pairs, { required String monthKey } ) async {
    if ( pairs.isEmpty ) {
      return right(const []);
    }

    final firstDay = DateFormat("yyyy-MM").parseStrict(monthKey);
    final lastDay = DateTime(firstDay.year, firstDay.month + 1, 0);
    final format = DateFormat("yyyy-MM-dd");

    return _repo.getClosingRates(pairs, startDate: format.format(firstDay), endDate: format.format(lastDay));
  }
}
