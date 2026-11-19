import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/exchange_rate_model.dart';

import '../../../helpers/quote_helpers.dart';

void main() {
  Map<String, dynamic> brapiJson({ String bidPrice = "5.3890" }) => {
    "fromCurrency": "USD",
    "toCurrency": "BRL",
    "name": "Dólar Americano/Real Brasileiro",
    "bidPrice": bidPrice,
    "askPrice": "5.3900",
    "updatedAtTimestamp": "1763566200",
  };

  Map<String, dynamic> historicalJson( List<Map<String, dynamic>> observations ) => {
    "fromCurrency": "USD",
    "toCurrency": "BRL",
    "observations": observations,
  };

  group( 'ExchangeRateModel.fromBrapiJson', () {
    test( 'should read the pair, the bid price as text and the timestamp in seconds (UTC)', () {
      // Act
      final model = ExchangeRateModel.fromBrapiJson(brapiJson());

      // Assert
      expect(model.fromAcronym, "USD");
      expect(model.toAcronym, "BRL");
      expect(model.pair, "USD-BRL");
      expect(model.rateScaled, BigInt.from(538900000));
      expect(model.quotedAt, DateTime.fromMillisecondsSinceEpoch(1763566200000, isUtc: true));
      expect(model.quotedAt.isUtc, isTrue);
    } );

    test( 'should throw a FormatException when the rate is zero', () {
      // Act / Assert
      expect(() => ExchangeRateModel.fromBrapiJson(brapiJson(bidPrice: "0.0000")), throwsFormatException);
    } );

    test( 'should throw a FormatException when the rate is not a decimal', () {
      // Act / Assert
      expect(() => ExchangeRateModel.fromBrapiJson(brapiJson(bidPrice: "abc")), throwsFormatException);
      expect(() => ExchangeRateModel.fromBrapiJson(brapiJson(bidPrice: "-5.3")), throwsFormatException);
    } );

    test( 'should throw a FormatException when the timestamp is not a number', () {
      // Act / Assert
      expect(() => ExchangeRateModel.fromBrapiJson(brapiJson()..["updatedAtTimestamp"] = "now"), throwsFormatException);
    } );

    test( 'should throw a TypeError when the bid price is a number', () {
      // Act / Assert
      expect(() => ExchangeRateModel.fromBrapiJson(brapiJson()..["bidPrice"] = 5.38), throwsA(isA<TypeError>()));
    } );
  } );

  group( 'ExchangeRateModel.tryFromHistoricalJson', () {
    test( 'should take the last date of the period as the closing rate', () {
      // Arrange
      final json = historicalJson([
        {"date": "2026-02-27", "value": 5.70},
        {"date": "2026-02-02", "value": 5.40},
        {"date": "2026-02-26", "value": 5.60},
      ]);

      // Act
      final model = ExchangeRateModel.tryFromHistoricalJson(json);

      // Assert
      expect(model?.pair, "USD-BRL");
      expect(model?.rateScaled, BigInt.from(570000000));
      expect(model?.quotedAt, DateTime.utc(2026, 2, 27));
    } );

    test( 'should read an int value', () {
      // Act
      final model = ExchangeRateModel.tryFromHistoricalJson(historicalJson([{"date": "2026-02-27", "value": 6}]));

      // Assert
      expect(model?.rateScaled, BigInt.from(600000000));
    } );

    test( 'should return null when the period has no observation', () {
      // Act / Assert
      expect(ExchangeRateModel.tryFromHistoricalJson(historicalJson(const [])), isNull);
    } );

    test( 'should throw a FormatException when the last value is zero or negative', () {
      // Act / Assert
      expect(() => ExchangeRateModel.tryFromHistoricalJson(historicalJson([{"date": "2026-02-27", "value": 0}])), throwsFormatException);
      expect(() => ExchangeRateModel.tryFromHistoricalJson(historicalJson([{"date": "2026-02-27", "value": -1.5}])), throwsFormatException);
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
