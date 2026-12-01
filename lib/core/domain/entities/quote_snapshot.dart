import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/crypto_price_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';

/// Quotations available at a given moment. Lookups use only the ISO codes, never the symbol.
/// An empty snapshot means "no quotation": nothing is converted.
class QuoteSnapshot extends Equatable {
  final Map<String, ExchangeRateEntity> _rates;
  final Map<String, CryptoPriceEntity> _cryptoPrices;

  /// When the quotations were fetched (UTC); null when empty.
  final DateTime? updatedAt;

  const QuoteSnapshot.empty() : _rates = const {}, _cryptoPrices = const {}, updatedAt = null;

  QuoteSnapshot({
    List<ExchangeRateEntity> rates = const [],
    List<CryptoPriceEntity> cryptoPrices = const [],
    this.updatedAt,
  }) : _rates = Map.unmodifiable({ for ( final rate in rates ) rate.pair: rate }),
       _cryptoPrices = Map.unmodifiable({ for ( final price in cryptoPrices ) price.key: price });

  bool get isEmpty => _rates.isEmpty && _cryptoPrices.isEmpty;

  List<ExchangeRateEntity> get rates => _rates.values.toList();

  List<CryptoPriceEntity> get cryptoPrices => _cryptoPrices.values.toList();

  ExchangeRateEntity? rate( String fromAcronym, String toAcronym ) {
    return _rates[ExchangeRateEntity.pairOf(fromAcronym, toAcronym)];
  }

  /// [amountInCents] in [from] converted to [to]. The same currency returns the value itself;
  /// null when there is no quotation for the pair (or the result is above the ceiling).
  int? convert( int amountInCents, { required String from, required String to }) {
    if ( from.trim() == to.trim() ) {
      return amountInCents;
    }

    final exchangeRate = rate(from, to);
    if ( exchangeRate == null ) {
      return null;
    }

    return QuoteConverter.convert(amountInCents, exchangeRate.rateScaled);
  }

  /// Price of one unit of the crypto [ticker] in [coinAcronym], or null without a price.
  CryptoPriceEntity? cryptoPrice( String ticker, String coinAcronym ) {
    return _cryptoPrices[CryptoPriceEntity.keyOf(ticker, coinAcronym)];
  }

  /// Market value of a crypto [account] in its own currency, or null without a price.
  int? marketValue( AccountEntity account ) {
    final ticker = account.cryptoTicker;
    if ( ticker == null || !account.isCrypto ) {
      return null;
    }

    final price = cryptoPrice(ticker, account.coinAcronym ?? "");
    if ( price == null ) {
      return null;
    }

    return QuoteConverter.marketValue(account.qtdStock, price.priceScaled);
  }

  @override
  List<Object?> get props => [_rates, _cryptoPrices, updatedAt];
}
