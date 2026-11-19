import 'package:ithring_vest/core/data/repositories/quote_repo.dart';
import 'package:ithring_vest/core/domain/entities/crypto_price_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart';

import 'mocks.dart';

/// Fixed moment of the quotations in the tests (UTC).
final DateTime quoteTime = DateTime.utc(2026, 11, 19, 15, 30);

/// Real [QuoteMobx] over a mocked repo: with data in a single currency it never calls the repo.
QuoteMobx buildQuoteMobx({ QuoteRepo? repo, AppClock clock = const AppClock() }) {
  return QuoteMobx(QuoteUseCase(repo ?? MockQuoteRepo()), clock);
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
