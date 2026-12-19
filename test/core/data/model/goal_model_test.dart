import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/goal_model.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';

import '../../../helpers/fixtures/financial_health_fixtures.dart';

void main() {
  final now = DateTime.utc(2026, 11, 19, 12);

  Map<String, dynamic> goalJson( { String? deadline = "2027-06-30T03:00:00.000Z" } ) {
    return {
      "id": "goal",
      "name": "Trip",
      "account_id": "account",
      "target_amount": 1000000,
      "monthly_contribution": 50000,
      "importance": "high",
      "deadline": deadline,
      "coin_acronym": "USD",
      "coin_symbol": "\$",
      "thousand_separator": ",",
      "decimal_separator": ".",
      "decimal_places": 2,
      "created_at": "2026-11-01T00:00:00.000Z",
      "updated_at": "2026-11-01T00:00:00.000Z",
    };
  }

  group( 'GoalModel.fromJson', () {
    test( 'should read every field, keeping the currency of the goal', () {
      // Act
      final model = GoalModel.fromJson(goalJson());

      // Assert
      expect(model.id, "goal");
      expect(model.name, "Trip");
      expect(model.accountId, "account");
      expect(model.targetAmount, 1000000);
      expect(model.monthlyContribution, 50000);
      expect(model.importance, GoalImportanceEnum.high);
      expect(model.deadline, DateTime.utc(2027, 6, 30, 3));
      expect(model.coinAcronym, "USD");
      expect(model.coinSymbol, "\$");
      expect(model.thousandSeparator, ",");
      expect(model.decimalSeparator, ".");
      expect(model.decimalPlaces, 2);
    } );

    test( 'should read a goal without deadline', () {
      // Act
      final model = GoalModel.fromJson(goalJson(deadline: null));

      // Assert
      expect(model.deadline, isNull);
      expect(model.hasDeadline, isFalse);
    } );

    test( 'should throw a TypeError when a required field is missing', () {
      for ( final field in ["id", "name", "account_id", "target_amount", "monthly_contribution", "importance", "coin_acronym", "decimal_places"] ) {
        // Arrange
        final json = goalJson()..remove(field);

        // Act / Assert
        expect(() => GoalModel.fromJson(json), throwsA(isA<TypeError>()), reason: field);
      }
    } );

    test( 'should throw a TypeError when an amount is not an int', () {
      // Arrange
      final json = goalJson()..["target_amount"] = 10000.5;

      // Act / Assert
      expect(() => GoalModel.fromJson(json), throwsA(isA<TypeError>()));
    } );

    test( 'should throw a FormatException for an unknown importance', () {
      // Arrange
      final json = goalJson()..["importance"] = "urgent";

      // Act / Assert
      expect(() => GoalModel.fromJson(json), throwsA(isA<FormatException>()));
    } );
  } );

  group( 'GoalModel.fromEntity', () {
    test( 'should keep the id and every field of an existing goal', () {
      // Arrange
      final entity = buildGoal(deadline: DateTime.utc(2027, 1, 31), importance: GoalImportanceEnum.low);

      // Act
      final model = GoalModel.fromEntity(entity);

      // Assert
      // Equatable also compares the runtime type, so the fields are compared through props.
      expect(model.props, entity.props);
    } );

    test( 'should generate a random id for a new goal (blank id)', () {
      // Arrange
      final entity = buildGoal(id: "  ");

      // Act
      final first = GoalModel.fromEntity(entity);
      final second = GoalModel.fromEntity(entity);

      // Assert
      expect(first.id, hasLength(20));
      expect(first.id, isNot(second.id));
      expect(first.name, entity.name);
    } );
  } );

  group( 'GoalModel.toJson', () {
    test( 'should write the full document with the currency and the dates in UTC', () {
      // Arrange
      final model = GoalModel.fromEntity(buildGoal(deadline: DateTime.utc(2027, 1, 31)));

      // Act
      final json = model.toJson(now: now);

      // Assert
      expect(json, {
        "id": "goal",
        "name": "Trip",
        "account_id": "account",
        "coin_acronym": "BRL",
        "coin_symbol": "R\$",
        "thousand_separator": ".",
        "decimal_separator": ",",
        "decimal_places": 2,
        "target_amount": 1000000,
        "monthly_contribution": 50000,
        "importance": "medium",
        "deadline": "2027-01-31T00:00:00.000Z",
        "updated_at": "2026-11-19T12:00:00.000Z",
        "created_at": "2026-11-19T12:00:00.000Z",
      });
    } );

    test( 'should convert a local "now" to UTC', () {
      // Arrange
      final local = DateTime(2026, 11, 19, 9);

      // Act
      final json = GoalModel.fromEntity(buildGoal()).toJson(now: local);

      // Assert
      expect(json["created_at"], local.toUtc().toIso8601String());
      expect(json["deadline"], isNull);
    } );

    test( 'should round trip through fromJson', () {
      // Arrange
      final model = GoalModel.fromEntity(buildGoal(deadline: DateTime.utc(2027, 1, 31), monthlyContribution: 0));

      // Act
      final restored = GoalModel.fromJson(model.toJson(now: now));

      // Assert
      expect(restored, model);
      expect(restored.hasMonthlyContribution, isFalse);
    } );
  } );

  group( 'GoalModel.updateJson', () {
    test( 'should write only the fields that can change (never the account nor the currency)', () {
      // Arrange
      final model = GoalModel.fromEntity(buildGoal(importance: GoalImportanceEnum.high));

      // Act
      final json = model.updateJson(now: now);

      // Assert
      expect(json, {
        "id": "goal",
        "name": "Trip",
        "target_amount": 1000000,
        "monthly_contribution": 50000,
        "importance": "high",
        "deadline": null,
        "updated_at": "2026-11-19T12:00:00.000Z",
      });
    } );
  } );
}
