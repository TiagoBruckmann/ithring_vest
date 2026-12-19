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
    "categories_count": 6,
    "categories_with_limit": 4,
    "categories_within_limit": 3,
    "has_releases": true,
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
      expect(model.categoriesCount, 6);
      expect(model.categoriesWithLimit, 4);
      expect(model.categoriesWithinLimit, 3);
      expect(model.hasReleases, isTrue);
      expect(model.hasData, isTrue);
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
        categoriesCount: 2,
        categoriesWithLimit: 1,
        categoriesWithinLimit: 1,
        hasReleases: true,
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

    test( 'should throw a TypeError when a financial health field is missing', () {
      // Arrange: caches of an older version are discarded by version before reaching here.
      for ( final field in ["categories_count", "categories_with_limit", "categories_within_limit", "has_releases"] ) {
        final withoutField = Map<String, dynamic>.of(json)..remove(field);

        // Act / Assert
        expect(() => MonthlySummaryModel.fromJson(withoutField), throwsA(isA<TypeError>()), reason: field);
      }
    } );

    test( 'should have no data for the financial health without categories', () {
      // Arrange
      final withoutCategories = Map<String, dynamic>.of(json)
        ..["categories_count"] = 0
        ..["has_releases"] = false;

      // Act
      final model = MonthlySummaryModel.fromJson(withoutCategories);

      // Assert
      expect(model.hasData, isFalse);
      expect(model.hasReleases, isFalse);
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
