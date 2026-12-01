import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/data/repositories/quote_repo.dart';
import 'package:ithring_vest/core/domain/entities/crypto_price_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart';
import 'package:mocktail/mocktail.dart';

import 'mocks.dart';

/// Fixed moment of the quotations in the tests (UTC).
final DateTime quoteTime = DateTime.utc(2026, 11, 19, 15, 30);

const List<String> _testCurrencies = ["BRL", "USD", "EUR", "GBP", "JPY", "CNY", "AUD", "CAD", "CHF", "INR"];

/// Pairs the mocked API quotes: every pair among the app currencies, and BTC/ETH in BRL, USD
/// and EUR (like the AwesomeAPI).
final Set<String> testAvailablePairs = {
  for ( final from in _testCurrencies )
    for ( final to in _testCurrencies )
      if ( from != to ) "$from-$to",
  for ( final ticker in ["BTC", "ETH"] )
    for ( final coin in ["BRL", "USD", "EUR"] ) "$ticker-$coin",
};

/// Real [QuoteMobx] over a mocked repo: with data in a single currency it never calls the repo.
QuoteMobx buildQuoteMobx({ QuoteRepo? repo, AppClock clock = const AppClock() }) {
  return QuoteMobx(QuoteUseCase(repo ?? MockQuoteRepo()), clock);
}

/// Mocked [repo] quoting the [available] pairs (default [testAvailablePairs]) and answering
/// `getLastRates` with [rates] (crypto prices are rates like "BTC-BRL") or with [failure].
void stubQuotes( QuoteRepo repo, { List<ExchangeRateEntity> rates = const [], Failure? failure, Set<String>? available }) {
  when(repo.getAvailablePairs).thenAnswer((_) async => right(available ?? testAvailablePairs));
  when(() => repo.getLastRates(any())).thenAnswer((_) async => ( failure != null ) ? left(failure) : right(rates));
}

/// Rate [from] -> [to] given as a decimal text (e.g. "5.25").
ExchangeRateEntity buildRate( String from, String to, String rate, { DateTime? quotedAt }) {
  return ExchangeRateEntity(
    fromAcronym: from,
    toAcronym: to,
    rateScaled: QuoteConverter.parseScaled(rate) ?? BigInt.zero,
    quotedAt: quotedAt ?? quoteTime,
  );
}

/// Price of one [ticker] in [coin] given as a decimal text (e.g. "500000").
CryptoPriceEntity buildCryptoPrice( String ticker, String coin, String price ) {
  return CryptoPriceEntity(
    ticker: ticker,
    coinAcronym: coin,
    priceScaled: QuoteConverter.parseScaled(price) ?? BigInt.zero,
    quotedAt: quoteTime,
  );
}
