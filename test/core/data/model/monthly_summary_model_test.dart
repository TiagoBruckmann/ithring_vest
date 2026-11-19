import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/monthly_summary_model.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';

void main() {
  final json = <String, dynamic>{
    "month_key": "2026-05",
    "revenue": 1000000,
    "essential_spent": 450000,
    "non_essential_spent": 250050,
    "coin_acronym": "BRL",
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

      // Act / Assert
      expect(() => MonthlySummaryModel.fromJson(withoutCoin), throwsA(isA<TypeError>()));
    } );

    test( 'should throw a TypeError when an amount is not an int', () {
      // Arrange
      final withDouble = Map<String, dynamic>.of(json)..["revenue"] = 10.5;

      // Act / Assert
      expect(() => MonthlySummaryModel.fromJson(withDouble), throwsA(isA<TypeError>()));
    } );
  } );
}
