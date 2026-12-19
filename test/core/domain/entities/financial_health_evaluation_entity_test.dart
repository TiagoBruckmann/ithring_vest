import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';

void main() {
  final evaluatedAt = DateTime.utc(2026, 11, 19, 12);

  FinancialHealthEvaluationEntity build({ int? score = 75, int netWorth = 100000, List<String> recommendations = const [] }) {
    return FinancialHealthEvaluationEntity(
      score: score,
      level: ( score == null ) ? null : FinancialHealthLevelEnum.fromScore(score),
      isComplete: true,
      dataConfidence: 100,
      pillars: const [],
      netWorth: netWorth,
      coinAcronym: "BRL",
      evaluatedAt: evaluatedAt,
      matrixVersion: 1,
      recommendations: recommendations,
    );
  }

  group( 'FinancialHealthEvaluationEntity', () {
    test( 'should have a score only when it is not null', () {
      // Act / Assert
      expect(build().hasScore, isTrue);
      expect(build(score: 0).hasScore, isTrue);
      expect(build(score: null).hasScore, isFalse);
    } );

    test( 'should default to no strengths, improvements and recommendations', () {
      // Act
      final entity = build();

      // Assert
      expect(entity.strengths, isEmpty);
      expect(entity.improvements, isEmpty);
      expect(entity.recommendations, isEmpty);
    } );

    test( 'should compare by every field', () {
      // Act / Assert
      expect(build(), build());
      expect(build(), isNot(build(netWorth: 1)));
      expect(build(), isNot(build(recommendations: ["build_reserve"])));
      expect(
        FinancialHealthEvaluationEntity(
          score: 75, level: FinancialHealthLevelEnum.good, isComplete: true, dataConfidence: 100, pillars: const [], netWorth: 100000,
          coinAcronym: "BRL", evaluatedAt: evaluatedAt, matrixVersion: 1, strengths: const [FinancialHealthIndicatorEnum.savingsRate],
        ),
        isNot(build()),
      );
    } );

    test( 'should not expose the net worth in toString', () {
      // Act
      final text = build(netWorth: 987654).toString();

      // Assert
      expect(text, "FinancialHealthEvaluationEntity(75, v1)");
      expect(text, isNot(contains("987654")));
    } );
  } );
}
