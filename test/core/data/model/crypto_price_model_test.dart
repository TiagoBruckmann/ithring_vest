import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/crypto_price_model.dart';

void main() {
  Map<String, dynamic> brapiJson({ Object price = 512345.67 }) => {
    "currency": "BRL",
    "coin": "BTC",
    "coinName": "Bitcoin",
    "regularMarketPrice": price,
    "regularMarketTime": "2026-11-19T12:30:00.000-03:00",
  };

  group( 'CryptoPriceModel.fromBrapiJson', () {
    test( 'should read the ticker, the ISO code, the price scaled and the time in UTC', () {
      // Act
      final model = CryptoPriceModel.fromBrapiJson(brapiJson());

      // Assert
      expect(model.ticker, "BTC");
      expect(model.coinAcronym, "BRL");
      expect(model.key, "BTC-BRL");
      expect(model.priceScaled, BigInt.parse("51234567000000"));
      expect(model.quotedAt, DateTime.utc(2026, 11, 19, 15, 30));
      expect(model.quotedAt.isUtc, isTrue);
    } );

    test( 'should read an int price', () {
      // Act
      final model = CryptoPriceModel.fromBrapiJson(brapiJson(price: 500000));

      // Assert
      expect(model.priceScaled, BigInt.parse("50000000000000"));
    } );

    test( 'should throw a FormatException when the price is zero', () {
      // Act / Assert
      expect(() => CryptoPriceModel.fromBrapiJson(brapiJson(price: 0)), throwsFormatException);
    } );

    test( 'should throw a FormatException when the price is negative or not finite', () {
      // Act / Assert
      expect(() => CryptoPriceModel.fromBrapiJson(brapiJson(price: -1)), throwsFormatException);
      expect(() => CryptoPriceModel.fromBrapiJson(brapiJson(price: double.nan)), throwsFormatException);
    } );

    test( 'should throw a TypeError when the price is not a number', () {
      // Act / Assert
      expect(() => CryptoPriceModel.fromBrapiJson(brapiJson(price: "500000")), throwsA(isA<TypeError>()));
    } );
  } );
}
