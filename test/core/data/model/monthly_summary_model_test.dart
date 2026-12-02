import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/monthly_summary_model.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';

import '../../../helpers/quote_helpers.dart';

void main() {
  final json = <String, dynamic>{
    "month_key": "2026-05",
    "revenue": 1000000,
    "essential_spent": 450000,
    "non_essential_spent": 250050,
    "investments": 120000,
    "coin_acronym": "BRL",
    "exchange_rates": <Map<String, dynamic>>[],
    "is_partial": false,
  };

  group( 'MonthlySummaryModel', () {
    test( 'should read every field from the json', () {
      // Act
      final model = MonthlySummaryModel.fromJson(json);

      // Assert
      expect(model.monthKey, "2026-05");
      expect(model.revenue, 1000000);
      expect(model.essentialSpent, 450000);
      expect(model.nonEssentialSpent, 250050);
      expect(model.investments, 120000);
      expect(model.coinAcronym, "BRL");
    } );

    test( 'should write back the same json (round trip)', () {
      // Act
      final result = MonthlySummaryModel.fromJson(json).toJson();

      // Assert
      expect(result, json);
    } );

    test( 'should keep every field when built from the entity', () {
      // Arrange
      const entity = MonthlySummaryEntity(
        monthKey: "2025-12",
        revenue: 0,
        essentialSpent: -100,
        nonEssentialSpent: 99999999999999,
        investments: 7500,
        coinAcronym: "JPY",
      );

      // Act
      final model = MonthlySummaryModel.fromEntity(entity);

      // Assert
      // Equatable also compares the runtime type, so the fields are compared through props.
      expect(model.props, entity.props);
      expect(MonthlySummaryModel.fromJson(model.toJson()), model);
    } );

    test( 'should throw a TypeError when a required field is missing', () {
      // Arrange
      final withoutCoin = Map<String, dynamic>.of(json)..remove("coin_acronym");
      // A summary cached before the investments: it fails and the month is read again.
      final withoutInvestments = Map<String, dynamic>.of(json)..remove("investments");

      // Act / Assert
      expect(() => MonthlySummaryModel.fromJson(withoutCoin), throwsA(isA<TypeError>()));
      expect(() => MonthlySummaryModel.fromJson(withoutInvestments), throwsA(isA<TypeError>()));
    } );

    test( 'should throw a TypeError when an amount is not an int', () {
      // Arrange
      final withDouble = Map<String, dynamic>.of(json)..["revenue"] = 10.5;

      // Act / Assert
      expect(() => MonthlySummaryModel.fromJson(withDouble), throwsA(isA<TypeError>()));
    } );
  } );

  group( 'MonthlySummaryModel quotations', () {
    test( 'should default to no rates and not partial when the fields are missing', () {
      // Arrange
      final withoutQuotes = Map<String, dynamic>.of(json)
        ..remove("exchange_rates")
        ..remove("is_partial");

      // Act
      final model = MonthlySummaryModel.fromJson(withoutQuotes);

      // Assert
      expect(model.exchangeRates, isEmpty);
      expect(model.isPartial, isFalse);
    } );

    test( 'should round trip the closing rates and the partial flag', () {
      // Arrange
      final entity = MonthlySummaryEntity(
        monthKey: "2026-01",
        revenue: 100000,
        essentialSpent: 5250,
        nonEssentialSpent: 0,
        coinAcronym: "BRL",
        exchangeRates: [buildRate("USD", "BRL", "5.25", quotedAt: DateTime.utc(2026, 1, 30))],
        isPartial: true,
      );

      // Act
      final json = MonthlySummaryModel.fromEntity(entity).toJson();
      final restored = MonthlySummaryModel.fromJson(json);

      // Assert
      expect(json["is_partial"], isTrue);
      expect(json["exchange_rates"], [
        {"from": "USD", "to": "BRL", "rate_scaled": "525000000", "quoted_at": "2026-01-30T00:00:00.000Z"},
      ]);
      expect(restored.isPartial, isTrue);
      expect(restored.exchangeRates.single.props, entity.exchangeRates.single.props);
    } );
  } );
}
