import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/enums/indicator_status_enum.dart';

void main() {
  IndicatorResultEntity indicator( IndicatorStatusEnum status ) {
    return IndicatorResultEntity(indicator: FinancialHealthIndicatorEnum.expenseRatio, status: status, weight: 40);
  }

  PillarResultEntity build({ int? score, List<IndicatorResultEntity> indicators = const [] }) {
    return PillarResultEntity(pillar: FinancialHealthPillarEnum.control, weight: 25, indicators: indicators, score: score);
  }

  group( 'PillarResultEntity', () {
    test( 'should be pending without a score', () {
      // Act / Assert
      expect(build().isPending, isTrue);
      expect(build().points, isNull);
      expect(build(score: 0).isPending, isFalse);
    } );

    test( 'should round the score to whole points (half up)', () {
      // Act / Assert
      expect(build(score: 0).points, 0);
      expect(build(score: 7449).points, 74);
      expect(build(score: 7450).points, 75);
      expect(build(score: 10000).points, 100);
    } );

    test( 'should be partial when an indicator lacks data or failed', () {
      // Act / Assert
      expect(build(indicators: [indicator(IndicatorStatusEnum.calculated), indicator(IndicatorStatusEnum.insufficientData)]).isPartial, isTrue);
      expect(build(indicators: [indicator(IndicatorStatusEnum.error)]).isPartial, isTrue);
    } );

    test( 'should not be partial with calculated and not applicable indicators only', () {
      // Act / Assert
      expect(build(indicators: [indicator(IndicatorStatusEnum.calculated), indicator(IndicatorStatusEnum.notApplicable)]).isPartial, isFalse);
      expect(build().isPartial, isFalse);
    } );

    test( 'should compare by value and describe the pillar', () {
      // Act / Assert
      expect(build(score: 5000), build(score: 5000));
      expect(build(score: 5000), isNot(build(score: 5001)));
      expect(build(score: 5000).toString(), "PillarResultEntity(control, 5000)");
    } );
  } );
}
