import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';

void main() {
  IndicatorResultEntity build({
    IndicatorStatusEnum status = IndicatorStatusEnum.calculated,
    int? score = 8000,
    int? value = 8000,
    bool isPartial = false,
  }) {
    return IndicatorResultEntity(
      indicator: FinancialHealthIndicatorEnum.savingsRate,
      status: status,
      weight: 25,
      score: score,
      value: value,
      isPartial: isPartial,
    );
  }

  group( 'IndicatorResultEntity', () {
    test( 'should be calculated only with the calculated status', () {
      // Act / Assert
      expect(build().isCalculated, isTrue);
      expect(build(status: IndicatorStatusEnum.insufficientData, score: null).isCalculated, isFalse);
      expect(build(status: IndicatorStatusEnum.notApplicable, score: null).isCalculated, isFalse);
      expect(build(status: IndicatorStatusEnum.error, score: null).isCalculated, isFalse);
    } );

    test( 'should default to no score, no value and not partial', () {
      // Arrange
      IndicatorResultEntity minimal( int weight ) {
        return IndicatorResultEntity(indicator: FinancialHealthIndicatorEnum.diversification, status: IndicatorStatusEnum.notApplicable, weight: weight);
      }

      // Act
      final entity = minimal(25);

      // Assert
      expect(entity.score, isNull);
      expect(entity.value, isNull);
      expect(entity.isPartial, isFalse);
    } );

    test( 'should compare by every field', () {
      // Act / Assert
      expect(build(), build());
      expect(build(), isNot(build(score: 7000)));
      expect(build(), isNot(build(value: 1)));
      expect(build(), isNot(build(isPartial: true)));
    } );

    test( 'should describe the indicator by key, status and score', () {
      // Act / Assert
      expect(build().toString(), "IndicatorResultEntity(savings_rate, calculated, 8000)");
    } );
  } );
}
