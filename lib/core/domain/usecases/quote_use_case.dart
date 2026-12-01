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
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';

/// Quotations (AwesomeAPI) used to convert currencies and value crypto accounts.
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

  /// Fetches every quotation of [request] in a single request, asking only the pairs the API
  /// quotes. A currency pair the API does not quote is asked inverted (1 / rate) when only the
  /// opposite pair exists; crypto is asked only directly. What the API does not quote at all
  /// is left out ("no quotation").
  Future<Either<Failure, QuoteSnapshot>> getQuotes( QuoteRequest request, { required DateTime now } ) async {
    if ( request.isEmpty ) {
      return right(const QuoteSnapshot.empty());
    }

    final availableResponse = await _repo.getAvailablePairs();
    if ( availableResponse case Left( value: final failure ) ) {
      return left(failure);
    }

    final available = availableResponse.getOrElse(( _ ) => const {});
    final currencyRoutes = _routes(request.currencyPairs, available, allowInverse: true);
    final cryptoRoutes = _routes(
      request.cryptoPairs.map((pair) => CryptoPriceEntity.keyOf(pair.ticker, pair.coinAcronym)),
      available,
      allowInverse: false,
    );

    final askedPairs = { for ( final route in [...currencyRoutes, ...cryptoRoutes] ) route.asked };
    if ( askedPairs.isEmpty ) {
      return right(QuoteSnapshot(updatedAt: now.toUtc()));
    }

    final ratesResponse = await _repo.getLastRates(askedPairs.toList());
    return ratesResponse.map(( rates ) {
      final ratesByPair = { for ( final rate in rates ) rate.pair: rate };
      final prices = [
        for ( final route in cryptoRoutes )
          if ( ratesByPair[route.asked] case final rate? )
            CryptoPriceEntity(ticker: rate.fromAcronym, coinAcronym: rate.toAcronym, priceScaled: rate.rateScaled, quotedAt: rate.quotedAt),
      ];

      return QuoteSnapshot(rates: _resolve(currencyRoutes, ratesByPair), cryptoPrices: prices, updatedAt: now.toUtc());
    });
  }

  /// Closing rates of [pairs] in the budget month [monthKey] (`yyyy-MM`): the last rate of the
  /// month, one request per pair (inverted when only the opposite pair is quoted). Fails when
  /// any request fails; a pair without rate in the month is just left out.
  Future<Either<Failure, List<ExchangeRateEntity>>> getMonthClosingRates( List<String> pairs, { required String monthKey } ) async {
    if ( pairs.isEmpty ) {
      return right(const []);
    }

    final availableResponse = await _repo.getAvailablePairs();
    if ( availableResponse case Left( value: final failure ) ) {
      return left(failure);
    }

    final routes = _routes(pairs, availableResponse.getOrElse(( _ ) => const {}), allowInverse: true);
    final askedPairs = { for ( final route in routes ) route.asked }.toList();

    final firstDay = DateFormat("yyyy-MM").parseStrict(monthKey);
    final lastDay = DateTime(firstDay.year, firstDay.month + 1, 0);
    final format = DateFormat("yyyyMMdd");

    final responses = await Future.wait(askedPairs.map((pair) {
      return _repo.getClosingRate(pair, startDate: format.format(firstDay), endDate: format.format(lastDay));
    }));

    final Map<String, ExchangeRateEntity> ratesByPair = {};
    for ( final response in responses ) {
      switch ( response ) {
        case Left( value: final failure ):
          return left(failure);
        case Right( value: final rate? ):
          ratesByPair[rate.pair] = rate;
        case Right():
          break;
      }
    }

    return right(_resolve(routes, ratesByPair));
  }

  /// How each of [pairs] is asked: directly when [available], else (with [allowInverse]) by
  /// the opposite pair. Pairs the API does not quote either way are left out.
  static List<_Route> _routes( Iterable<String> pairs, Set<String> available, { required bool allowInverse } ) {
    final List<_Route> routes = [];
    for ( final pair in pairs ) {
      if ( available.contains(pair) ) {
        routes.add(( needed: pair, asked: pair, isInverse: false ));
        continue;
      }

      final codes = pair.split("-");
      final opposite = ExchangeRateEntity.pairOf(codes.last, codes.first);
      if ( allowInverse && codes.length == 2 && available.contains(opposite) ) {
        routes.add(( needed: pair, asked: opposite, isInverse: true ));
      }
    }

    return routes;
  }

  /// Rates of the [routes] from the fetched [ratesByPair]; an inverse route turns the opposite
  /// rate into 1 / rate (`QuoteConverter.invertRate`).
  static List<ExchangeRateEntity> _resolve( List<_Route> routes, Map<String, ExchangeRateEntity> ratesByPair ) {
    final List<ExchangeRateEntity> rates = [];
    for ( final route in routes ) {
      final rate = ratesByPair[route.asked];
      if ( rate == null ) {
        continue;
      }

      if ( !route.isInverse ) {
        rates.add(rate);
        continue;
      }

      final inverse = QuoteConverter.invertRate(rate.rateScaled);
      if ( inverse != null ) {
        rates.add(ExchangeRateEntity(
          fromAcronym: rate.toAcronym,
          toAcronym: rate.fromAcronym,
          rateScaled: inverse,
          quotedAt: rate.quotedAt,
        ));
      }
    }

    return rates;
  }
}

/// A pair the app needs and the pair asked to the API for it (the opposite one when inverted).
typedef _Route = ({String needed, String asked, bool isInverse});
