import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/crypto_price_entity.dart';

void main() {
  final quotedAt = DateTime.utc(2026, 11, 19, 15, 30);

  CryptoPriceEntity price({ String ticker = "BTC", String coin = "BRL", int scaled = 100 }) {
    return CryptoPriceEntity(ticker: ticker, coinAcronym: coin, priceScaled: BigInt.from(scaled), quotedAt: quotedAt);
  }

  group( 'CryptoPriceEntity', () {
    test( 'should build the key with the ticker and the ISO code trimmed', () {
      // Act / Assert
      expect(CryptoPriceEntity.keyOf(" BTC ", " BRL"), "BTC-BRL");
      expect(price(ticker: "ETH", coin: "USD").key, "ETH-USD");
    } );

    test( 'should describe itself by the key', () {
      // Act / Assert
      expect(price().toString(), "CryptoPriceEntity(BTC-BRL)");
    } );

    test( 'should compare by value', () {
      // Act / Assert
      expect(price(), price());
      expect(price() == price(scaled: 1), isFalse);
      expect(price().props, ["BTC", "BRL", BigInt.from(100), quotedAt]);
    } );
  } );
}
