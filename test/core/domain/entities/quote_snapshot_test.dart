import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';
import 'package:ithring_vest/session.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/quote_helpers.dart';

void main() {
  setUp( () {
    Session.user = buildUser();
  } );

  group( 'QuoteSnapshot.empty', () {
    test( 'should have no quotation nor update date', () {
      // Act
      const snapshot = QuoteSnapshot.empty();

      // Assert
      expect(snapshot.isEmpty, isTrue);
      expect(snapshot.rates, isEmpty);
      expect(snapshot.cryptoPrices, isEmpty);
      expect(snapshot.updatedAt, isNull);
      expect(snapshot, QuoteSnapshot());
    } );
  } );

  group( 'QuoteSnapshot lookups', () {
    test( 'should not be empty with only rates or only crypto prices', () {
      // Act / Assert
      expect(QuoteSnapshot(rates: [buildRate("USD", "BRL", "5.25")]).isEmpty, isFalse);
      expect(QuoteSnapshot(cryptoPrices: [buildCryptoPrice("BTC", "BRL", "500000")]).isEmpty, isFalse);
    } );

    test( 'should index the rates and prices by pair, the last one winning', () {
      // Arrange
      final newer = buildRate("USD", "BRL", "5.30");
      final snapshot = QuoteSnapshot(
        rates: [buildRate("USD", "BRL", "5.25"), newer, buildRate("EUR", "BRL", "6")],
        cryptoPrices: [buildCryptoPrice("BTC", "BRL", "500000")],
        updatedAt: quoteTime,
      );

      // Assert
      expect(snapshot.rates, hasLength(2));
      expect(snapshot.rate("USD", "BRL"), newer);
      expect(snapshot.rate(" EUR ", "BRL"), isNotNull);
      expect(snapshot.rate("BRL", "USD"), isNull);
      expect(snapshot.cryptoPrices.single.key, "BTC-BRL");
      expect(snapshot.updatedAt, quoteTime);
    } );

    test( 'should compare by value', () {
      // Act / Assert
      expect(QuoteSnapshot(rates: [buildRate("USD", "BRL", "5.25")]), QuoteSnapshot(rates: [buildRate("USD", "BRL", "5.25")]));
      expect(QuoteSnapshot(rates: [buildRate("USD", "BRL", "5.25")]) == QuoteSnapshot(rates: [buildRate("USD", "BRL", "5.26")]), isFalse);
      expect(QuoteSnapshot(updatedAt: quoteTime) == QuoteSnapshot(), isFalse);
    } );
  } );

  group( 'QuoteSnapshot.convert', () {
    final snapshot = QuoteSnapshot(rates: [buildRate("USD", "BRL", "5.25")]);

    test( 'should return the value itself for the same currency, even without a rate', () {
      // Act / Assert
      expect(const QuoteSnapshot.empty().convert(1999, from: "BRL", to: " BRL "), 1999);
    } );

    test( 'should return null without a rate for the pair', () {
      // Act / Assert
      expect(snapshot.convert(1000, from: "EUR", to: "BRL"), isNull);
      // The inverse pair is never deduced.
      expect(snapshot.convert(1000, from: "BRL", to: "USD"), isNull);
    } );

    test( 'should convert by the rate of the pair', () {
      // Act / Assert
      expect(snapshot.convert(10000, from: "USD", to: "BRL"), 52500);
    } );

    test( 'should return null when the converted value is above the ceiling', () {
      // Act / Assert
      expect(snapshot.convert(CoinFormatter.maxAmountInCents, from: "USD", to: "BRL"), isNull);
    } );
  } );

  group( 'QuoteSnapshot.cryptoPrice', () {
    final price = buildCryptoPrice("BTC", "BRL", "500000");
    final snapshot = QuoteSnapshot(cryptoPrices: [price]);

    test( 'should find the price of the ticker in the currency, ignoring the outer spaces', () {
      // Act / Assert
      expect(snapshot.cryptoPrice("BTC", "BRL"), price);
      expect(snapshot.cryptoPrice(" BTC ", " BRL "), price);
    } );

    test( 'should return null without a price for the ticker in the currency', () {
      // Act / Assert
      expect(snapshot.cryptoPrice("BTC", "USD"), isNull);
      expect(snapshot.cryptoPrice("ETH", "BRL"), isNull);
      expect(const QuoteSnapshot.empty().cryptoPrice("BTC", "BRL"), isNull);
    } );
  } );

  group( 'QuoteSnapshot.marketValue', () {
    final snapshot = QuoteSnapshot(cryptoPrices: [buildCryptoPrice("BTC", "BRL", "500000")]);

    test( 'should return null for an account that is not crypto', () {
      // Act / Assert
      expect(snapshot.marketValue(buildAccount(amount: 1000)), isNull);
      expect(snapshot.marketValue(buildAccount().copyWith(cryptoTicker: " ")), isNull);
    } );

    test( 'should return null without a price for the ticker in the account currency', () {
      // Arrange
      final ethereum = buildAccount().copyWith(cryptoTicker: "ETH", qtdStock: 1);
      final bitcoinInUsd = buildAccount(coin: usd).copyWith(cryptoTicker: "BTC", qtdStock: 1);

      // Act / Assert
      expect(snapshot.marketValue(ethereum), isNull);
      expect(snapshot.marketValue(bitcoinInUsd), isNull);
    } );

    test( 'should value the quantity by the price', () {
      // Arrange
      final bitcoin = buildAccount(amount: 100000).copyWith(cryptoTicker: "BTC", qtdStock: 0.5);

      // Act / Assert
      expect(snapshot.marketValue(bitcoin), 25000000);
    } );
  } );
}
