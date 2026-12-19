import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/financial_health_record_model.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';

import '../../../helpers/fixtures/financial_health_fixtures.dart';

void main() {
  Map<String, dynamic> recordJson( { int? score = 72 } ) {
    return {
      "month_key": "2026-11",
      "score": score,
      "level": "good",
      "is_complete": false,
      "data_confidence": 85,
      "net_worth": 1500000,
      "coin_acronym": "BRL",
      "evaluated_at": "2026-11-19T12:00:00.000Z",
      "matrix_version": 1,
      "pillars": [
        {
          "pillar": "security",
          "score": 8000,
          "weight": 25,
          "indicators": [
            {"indicator": "emergency_reserve", "status": "calculated", "score": 8000, "value": 600, "weight": 40, "is_partial": true},
            {"indicator": "income_stability", "status": "insufficient_data", "score": null, "value": null, "weight": 30, "is_partial": false},
          ],
        },
        {"pillar": "planning", "score": null, "weight": 10, "indicators": <Map<String, dynamic>>[]},
      ],
    };
  }

  group( 'FinancialHealthRecordModel.fromJson', () {
    test( 'should read the evaluation, its pillars and indicators', () {
      // Act
      final model = FinancialHealthRecordModel.fromJson(recordJson());

      // Assert
      final evaluation = model.evaluation;
      expect(model.monthKey, "2026-11");
      expect(evaluation.score, 72);
      expect(evaluation.level, FinancialHealthLevelEnum.good);
      expect(evaluation.isComplete, isFalse);
      expect(evaluation.dataConfidence, 85);
      expect(evaluation.netWorth, 1500000);
      expect(evaluation.coinAcronym, "BRL");
      expect(evaluation.evaluatedAt, DateTime.utc(2026, 11, 19, 12));
      expect(evaluation.matrixVersion, 1);
      expect(evaluation.pillars.map((pillar) => pillar.pillar), [FinancialHealthPillarEnum.security, FinancialHealthPillarEnum.planning]);

      final security = evaluation.pillars.first;
      expect(security.score, 8000);
      expect(security.weight, 25);
      expect(security.indicators.first, buildIndicator(isPartial: true));
      expect(security.indicators.last.indicator, FinancialHealthIndicatorEnum.incomeStability);
      expect(security.indicators.last.status, IndicatorStatusEnum.insufficientData);
      expect(security.indicators.last.score, isNull);
      expect(security.indicators.last.value, isNull);
      expect(evaluation.pillars.last.isPending, isTrue);
    } );

    test( 'should keep the persisted level, never deriving it again from the score', () {
      // Arrange: the level of the matrix that evaluated the month wins over the current ranges.
      final json = recordJson(score: 95)..["level"] = "good";

      // Act
      final model = FinancialHealthRecordModel.fromJson(json);

      // Assert
      expect(model.evaluation.level, FinancialHealthLevelEnum.good);
    } );

    test( 'should throw on an unknown level', () {
      // Arrange
      final json = recordJson()..["level"] = "excellent";

      // Act / Assert
      expect(() => FinancialHealthRecordModel.fromJson(json), throwsFormatException);
    } );

    test( 'should have no level when there is no score', () {
      // Act
      final model = FinancialHealthRecordModel.fromJson(recordJson(score: null)..["level"] = null);

      // Assert
      expect(model.evaluation.score, isNull);
      expect(model.evaluation.level, isNull);
      expect(model.evaluation.hasScore, isFalse);
    } );

    test( 'should not persist strengths, improvements and recommendations', () {
      // Act
      final evaluation = FinancialHealthRecordModel.fromJson(recordJson()).evaluation;

      // Assert
      expect(evaluation.strengths, isEmpty);
      expect(evaluation.improvements, isEmpty);
      expect(evaluation.recommendations, isEmpty);
    } );

    test( 'should throw a TypeError when a required field is missing', () {
      for ( final field in ["month_key", "is_complete", "data_confidence", "net_worth", "coin_acronym", "evaluated_at", "matrix_version", "pillars"] ) {
        // Arrange
        final json = recordJson()..remove(field);

        // Act / Assert
        expect(() => FinancialHealthRecordModel.fromJson(json), throwsA(isA<TypeError>()), reason: field);
      }
    } );

    test( 'should throw a FormatException for an unknown pillar, indicator or status', () {
      // Arrange
      Map<String, dynamic> withPillar( Map<String, dynamic> pillar ) => recordJson()..["pillars"] = [pillar];
      final unknownPillar = withPillar({"pillar": "luck", "score": null, "weight": 10, "indicators": <dynamic>[]});
      final unknownIndicator = withPillar({
        "pillar": "security",
        "score": null,
        "weight": 10,
        "indicators": [{"indicator": "luck", "status": "calculated", "score": 1, "value": 1, "weight": 10, "is_partial": false}],
      });
      final unknownStatus = withPillar({
        "pillar": "security",
        "score": null,
        "weight": 10,
        "indicators": [{"indicator": "emergency_reserve", "status": "maybe", "score": 1, "value": 1, "weight": 10, "is_partial": false}],
      });

      // Act / Assert
      expect(() => FinancialHealthRecordModel.fromJson(unknownPillar), throwsA(isA<FormatException>()));
      expect(() => FinancialHealthRecordModel.fromJson(unknownIndicator), throwsA(isA<FormatException>()));
      expect(() => FinancialHealthRecordModel.fromJson(unknownStatus), throwsA(isA<FormatException>()));
    } );
  } );

  group( 'FinancialHealthRecordModel.toJson', () {
    test( 'should write the evaluation with the date in UTC and the enum keys', () {
      // Arrange
      final evaluation = buildEvaluation(
        score: 92,
        evaluatedAt: DateTime.utc(2026, 11, 19, 12),
        pillars: [
          buildPillar(
            pillar: FinancialHealthPillarEnum.wealth,
            indicators: [buildIndicator(indicator: FinancialHealthIndicatorEnum.netWorthEvolution, status: IndicatorStatusEnum.notApplicable, score: null, value: null)],
          ),
        ],
      );
      final model = FinancialHealthRecordModel.fromEntity(buildHealthRecord("2026-11", evaluation: evaluation));

      // Act
      final json = model.toJson();

      // Assert
      expect(json, {
        "month_key": "2026-11",
        "score": 92,
        "level": "very_good",
        "is_complete": true,
        "data_confidence": 100,
        "net_worth": 1500000,
        "coin_acronym": "BRL",
        "evaluated_at": "2026-11-19T12:00:00.000Z",
        "matrix_version": 1,
        "pillars": [
          {
            "pillar": "wealth",
            "score": 8000,
            "weight": 25,
            "indicators": [
              {"indicator": "net_worth_evolution", "status": "not_applicable", "score": null, "value": null, "weight": 40, "is_partial": false},
            ],
          },
        ],
      });
    } );

    test( 'should write a null level without score', () {
      // Arrange
      final model = FinancialHealthRecordModel.fromEntity(buildHealthRecord("2026-11", evaluation: buildEvaluation(score: null)));

      // Act
      final json = model.toJson();

      // Assert
      expect(json["score"], isNull);
      expect(json["level"], isNull);
    } );

    test( 'should convert a local evaluation date to UTC', () {
      // Arrange
      final local = DateTime(2026, 11, 19, 9, 30);
      final model = FinancialHealthRecordModel.fromEntity(buildHealthRecord("2026-11", evaluation: buildEvaluation(evaluatedAt: local)));

      // Act / Assert
      expect(model.toJson()["evaluated_at"], local.toUtc().toIso8601String());
    } );

    test( 'should round trip the record through fromJson', () {
      // Arrange
      final record = buildHealthRecord("2026-10");
      final model = FinancialHealthRecordModel.fromEntity(record);

      // Act
      final restored = FinancialHealthRecordModel.fromJson(model.toJson());

      // Assert
      expect(restored.props, record.props);
    } );
  } );
}
