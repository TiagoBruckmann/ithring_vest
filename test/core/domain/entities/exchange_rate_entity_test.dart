import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';

void main() {
  final quotedAt = DateTime.utc(2026, 11, 19, 15, 30);

  ExchangeRateEntity rate({ String from = "USD", String to = "BRL", int scaled = 525000000 }) {
    return ExchangeRateEntity(fromAcronym: from, toAcronym: to, rateScaled: BigInt.from(scaled), quotedAt: quotedAt);
  }

  group( 'ExchangeRateEntity', () {
    test( 'should build the pair in the AwesomeAPI format trimming the ISO codes', () {
      // Act / Assert
      expect(ExchangeRateEntity.pairOf(" USD ", "BRL "), "USD-BRL");
      expect(rate(from: "EUR", to: "USD").pair, "EUR-USD");
    } );

    test( 'should describe itself by the pair', () {
      // Act / Assert
      expect(rate().toString(), "ExchangeRateEntity(USD-BRL)");
    } );

    test( 'should compare by value', () {
      // Act / Assert
      expect(rate(), rate());
      expect(rate() == rate(scaled: 1), isFalse);
      expect(rate() == rate(to: "EUR"), isFalse);
      expect(rate().props, ["USD", "BRL", BigInt.from(525000000), quotedAt]);
    } );
  } );
}
