import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_matrix.dart';

void main() {
  void expectStrictlyDecreasing( List<int> values, { required String reason } ) {
    for ( var index = 1; index < values.length; index++ ) {
      expect(values[index], lessThan(values[index - 1]), reason: "$reason at $index");
    }
  }

  void expectStrictlyIncreasing( List<int> values, { required String reason } ) {
    for ( var index = 1; index < values.length; index++ ) {
      expect(values[index], greaterThan(values[index - 1]), reason: "$reason at $index");
    }
  }

  group( 'FinancialHealthMatrix weights', () {
    test( 'should be version 1', () {
      // Assert
      expect(FinancialHealthMatrix.version, 1);
    } );

    test( 'should have a weight for every pillar, adding up to 100', () {
      // Act
      final total = FinancialHealthMatrix.pillarWeights.values.fold<int>(0, (sum, weight) => sum + weight);

      // Assert
      expect(FinancialHealthMatrix.pillarWeights.keys.toSet(), FinancialHealthPillarEnum.values.toSet());
      expect(total, 100);
      expect(FinancialHealthMatrix.pillarWeights[FinancialHealthPillarEnum.security], 25);
      expect(FinancialHealthMatrix.pillarWeights[FinancialHealthPillarEnum.control], 25);
      expect(FinancialHealthMatrix.pillarWeights[FinancialHealthPillarEnum.credit], 20);
      expect(FinancialHealthMatrix.pillarWeights[FinancialHealthPillarEnum.wealth], 20);
      expect(FinancialHealthMatrix.pillarWeights[FinancialHealthPillarEnum.planning], 10);
    } );

    test( 'should have a positive weight for every indicator', () {
      for ( final indicator in FinancialHealthIndicatorEnum.values ) {
        // Assert
        expect(FinancialHealthMatrix.indicatorWeights[indicator], isNotNull, reason: indicator.key);
        expect(FinancialHealthMatrix.indicatorWeights[indicator], greaterThan(0), reason: indicator.key);
      }
    } );

    for ( final pillar in FinancialHealthPillarEnum.values ) {
      test( 'should add the weights of the ${pillar.key} indicators up to 100', () {
        // Act
        final total = FinancialHealthIndicatorEnum.values
            .where((indicator) => indicator.pillar == pillar)
            .fold<int>(0, (sum, indicator) => sum + ( FinancialHealthMatrix.indicatorWeights[indicator] ?? 0 ));

        // Assert
        expect(total, 100);
      } );
    }
  } );

  group( 'FinancialHealthMatrix tables', () {
    test( 'should increase the coverage scores from 0 to 100 over 6 months', () {
      // Assert
      expect(FinancialHealthMatrix.coverageScores, [0, 20, 40, 60, 75, 90, 100]);
      expectStrictlyIncreasing(FinancialHealthMatrix.coverageScores, reason: "coverage");
    } );

    test( 'should increase the diversification scores up to 100 at 5 classes', () {
      // Assert
      expect(FinancialHealthMatrix.diversificationScores, [20, 40, 60, 80, 100]);
      expectStrictlyIncreasing(FinancialHealthMatrix.diversificationScores, reason: "diversification");
    } );

    final lowerIsBetter = {
      "income stability": FinancialHealthMatrix.incomeStabilityBands,
      "expense ratio": FinancialHealthMatrix.expenseRatioBands,
      "debt ratio": FinancialHealthMatrix.debtRatioBands,
      "credit utilization": FinancialHealthMatrix.creditUtilizationBands,
      "high cost debt": FinancialHealthMatrix.highCostDebtBands,
    };

    for ( final entry in lowerIsBetter.entries ) {
      test( 'should have increasing thresholds and decreasing scores for the ${entry.key} (lower is better)', () {
        // Assert
        expect(entry.value.first.score, 100);
        expectStrictlyIncreasing(entry.value.map((band) => band.threshold).toList(), reason: "${entry.key} threshold");
        expectStrictlyDecreasing(entry.value.map((band) => band.score).toList(), reason: "${entry.key} score");
        expect(entry.value.every((band) => band.score >= 0 && band.score <= 100), isTrue);
      } );
    }

    final higherIsBetter = {
      "budget compliance": FinancialHealthMatrix.budgetComplianceBands,
      "savings rate": FinancialHealthMatrix.savingsRateBands,
      "net worth evolution": FinancialHealthMatrix.netWorthEvolutionBands,
      "investment rate": FinancialHealthMatrix.investmentRateBands,
    };

    for ( final entry in higherIsBetter.entries ) {
      test( 'should have decreasing thresholds and scores for the ${entry.key} (higher is better)', () {
        // Assert
        expect(entry.value.first.score, 100);
        expectStrictlyDecreasing(entry.value.map((band) => band.threshold).toList(), reason: "${entry.key} threshold");
        expectStrictlyDecreasing(entry.value.map((band) => band.score).toList(), reason: "${entry.key} score");
        expect(entry.value.every((band) => band.score >= 0 && band.score <= 100), isTrue);
      } );
    }

    test( 'should give 25 points per planning criterion (4 criteria = 100)', () {
      // Assert
      expect(FinancialHealthMatrix.planningCriterionScore * 4, 100);
    } );

    test( 'should keep the strength threshold above the improvement threshold', () {
      // Assert
      expect(FinancialHealthMatrix.strengthScore, greaterThan(FinancialHealthMatrix.improvementScore));
      expect(FinancialHealthMatrix.maxHighlights, 3);
    } );

    test( 'should look back 3 to 6 months', () {
      // Assert
      expect(FinancialHealthMatrix.recentMonths, 3);
      expect(FinancialHealthMatrix.incomeStabilityMonths, 6);
      expect(FinancialHealthMatrix.netWorthMinMonths, 3);
      expect(FinancialHealthMatrix.netWorthMaxMonths, 6);
    } );
  } );
}
