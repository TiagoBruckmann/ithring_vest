import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/exchange_rate_model.dart';

import '../../../helpers/quote_helpers.dart';

void main() {
  Map<String, dynamic> awesomeJson({ String bid = "5.3890" }) => {
    "code": "USD",
    "codein": "BRL",
    "name": "Dólar Americano/Real Brasileiro",
    "bid": bid,
    "ask": "5.3900",
    "timestamp": "1763566200",
  };

  group( 'ExchangeRateModel.fromAwesomeJson', () {
    test( 'should read the asked pair, the bid as text and the timestamp in seconds (UTC)', () {
      // Act
      final model = ExchangeRateModel.fromAwesomeJson(awesomeJson(), from: "USD", to: "BRL");

      // Assert
      expect(model.fromAcronym, "USD");
      expect(model.toAcronym, "BRL");
      expect(model.pair, "USD-BRL");
      expect(model.rateScaled, BigInt.from(538900000));
      expect(model.quotedAt, DateTime.fromMillisecondsSinceEpoch(1763566200000, isUtc: true));
      expect(model.quotedAt.isUtc, isTrue);
    } );

    test( 'should use the asked pair even without the codes in the item', () {
      // Act
      final model = ExchangeRateModel.fromAwesomeJson({"bid": "6.2", "timestamp": "1763566200"}, from: "EUR", to: "BRL");

      // Assert
      expect(model.pair, "EUR-BRL");
      expect(model.rateScaled, BigInt.from(620000000));
    } );

    test( 'should throw a FormatException when the rate is zero', () {
      // Act / Assert
      expect(() => ExchangeRateModel.fromAwesomeJson(awesomeJson(bid: "0.0000"), from: "USD", to: "BRL"), throwsFormatException);
    } );

    test( 'should throw a FormatException when the rate is not a decimal', () {
      // Act / Assert
      expect(() => ExchangeRateModel.fromAwesomeJson(awesomeJson(bid: "abc"), from: "USD", to: "BRL"), throwsFormatException);
      expect(() => ExchangeRateModel.fromAwesomeJson(awesomeJson(bid: "-5.3"), from: "USD", to: "BRL"), throwsFormatException);
    } );

    test( 'should throw a FormatException when the timestamp is not a number', () {
      // Act / Assert
      expect(() => ExchangeRateModel.fromAwesomeJson(awesomeJson()..["timestamp"] = "now", from: "USD", to: "BRL"), throwsFormatException);
    } );

    test( 'should throw a TypeError when the bid is a number', () {
      // Act / Assert
      expect(() => ExchangeRateModel.fromAwesomeJson(awesomeJson()..["bid"] = 5.38, from: "USD", to: "BRL"), throwsA(isA<TypeError>()));
    } );
  } );

  group( 'ExchangeRateModel cache json', () {
    test( 'should round trip through toJson and fromJson', () {
      // Arrange
      final model = ExchangeRateModel.fromEntity(buildRate("USD", "BRL", "5.38901234"));

      // Act
      final json = model.toJson();
      final restored = ExchangeRateModel.fromJson(json);

      // Assert
      expect(json, {
        "from": "USD",
        "to": "BRL",
        "rate_scaled": "538901234",
        "quoted_at": "2026-11-19T15:30:00.000Z",
      });
      expect(restored, model);
    } );

    test( 'should keep every field when built from the entity', () {
      // Arrange
      final entity = buildRate("EUR", "USD", "1.08");

      // Act
      final model = ExchangeRateModel.fromEntity(entity);

      // Assert
      expect(model.props, entity.props);
    } );

    test( 'should read the quotation date as UTC', () {
      // Act
      final model = ExchangeRateModel.fromJson({
        "from": "USD",
        "to": "BRL",
        "rate_scaled": "525000000",
        "quoted_at": "2026-11-19T12:30:00.000-03:00",
      });

      // Assert
      expect(model.quotedAt, DateTime.utc(2026, 11, 19, 15, 30));
      expect(model.quotedAt.isUtc, isTrue);
    } );

    test( 'should throw a TypeError when a field is missing', () {
      // Act / Assert
      expect(() => ExchangeRateModel.fromJson({"from": "USD", "to": "BRL"}), throwsA(isA<TypeError>()));
    } );
  } );
}
