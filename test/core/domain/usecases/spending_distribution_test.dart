import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/strategy_status.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';

void main() {
  final strategy503020 = UserFinancialBalanceEntity.default503020();

  SpendingDistribution distribution( {
    int revenue = 0,
    int essential = 0,
    int nonEssential = 0,
    int investments = 0,
    UserFinancialBalanceEntity? strategy,
  } ) {
    return SpendingDistribution(
      MonthlySummaryEntity(
        monthKey: "2026-05",
        revenue: revenue,
        essentialSpent: essential,
        nonEssentialSpent: nonEssential,
        investments: investments,
        coinAcronym: "BRL",
      ),
      strategy ?? strategy503020,
    );
  }

  group( 'SpendingDistribution percentages', () {
    test( 'should calculate the shares of the revenue in the x100 scale, truncating', () {
      // Arrange
      final result = distribution(revenue: 1000000, essential: 450000, nonEssential: 250050);

      // Assert
      expect(result.hasRevenue, isTrue);
      expect(result.essentialPercentage, 4500);
      // 2500.5 and 2999.5 are truncated, never rounded.
      expect(result.nonEssentialPercentage, 2500);
      expect(result.leftoverPercentage, 2999);
    } );

    test( 'should truncate periodic shares (1 of 3 is 33.33%)', () {
      // Arrange
      final result = distribution(revenue: 3, essential: 1, nonEssential: 2);

      // Assert
      expect(result.essentialPercentage, 3333);
      expect(result.nonEssentialPercentage, 6666);
      expect(result.leftoverPercentage, 0);
    } );

    test( 'should be zero for every group when there is no revenue, even with expenses', () {
      // Arrange
      final result = distribution(essential: 50000, nonEssential: 10000);

      // Assert
      expect(result.hasRevenue, isFalse);
      expect(result.essentialPercentage, 0);
      expect(result.nonEssentialPercentage, 0);
      expect(result.leftoverPercentage, 0);
    } );

    test( 'should go above 100% when the expenses are above the revenue, without leftover', () {
      // Arrange
      final result = distribution(revenue: 100000, essential: 150000, nonEssential: 40000);

      // Assert
      expect(result.essentialPercentage, 15000);
      expect(result.nonEssentialPercentage, 4000);
      expect(result.leftoverPercentage, 0);
    } );

    test( 'should not overflow when the monthly totals are above 9.2e14 cents', () {
      // Arrange
      // 1e15 x 10000 does not fit in 64 bits: the shares and limits use BigInt.
      const total = 1000000000000000;
      final result = distribution(revenue: total, essential: total, nonEssential: total ~/ 4);

      // Assert
      expect(result.essentialPercentage, 10000);
      expect(result.nonEssentialPercentage, 2500);
      expect(result.essentialLimit, total ~/ 2);
      expect(result.nonEssentialLimit, 300000000000000);
    } );

    test( 'should not overflow with the maximum amount', () {
      // Arrange
      const max = 99999999999999;
      final result = distribution(revenue: max, essential: max);

      // Assert
      expect(result.essentialPercentage, 10000);
      expect(result.essentialLimit, max ~/ 2);
    } );
  } );

  group( 'SpendingDistribution strategy and limits', () {
    test( 'should expose the 50/30/20 strategy and the limits of the month', () {
      // Arrange
      final result = distribution(revenue: 1000000);

      // Assert
      expect(result.plannedEssential, 5000);
      expect(result.plannedNonEssential, 3000);
      expect(result.plannedInvestments, 2000);
      expect(result.essentialLimit, 500000);
      expect(result.nonEssentialLimit, 300000);
      expect(result.investmentsLimit, 200000);
    } );

    test( 'should accept a strategy with decimals (33.5%) and truncate the limits', () {
      // Arrange
      final result = distribution(revenue: 100001, strategy: const UserFinancialBalanceEntity(33.5, 33.5, 33));

      // Assert
      expect(result.plannedEssential, 3350);
      expect(result.plannedNonEssential, 3350);
      expect(result.plannedInvestments, 3300);
      // 100001 x 33.5% = 33500.335 -> 33500.
      expect(result.essentialLimit, 33500);
      expect(result.investmentsLimit, 33000);
    } );

    test( 'should round the strategy to the x100 scale (33.456% -> 3346)', () {
      // Arrange
      final result = distribution(revenue: 100, strategy: const UserFinancialBalanceEntity(33.456, 33.454, 0));

      // Assert
      expect(result.plannedEssential, 3346);
      expect(result.plannedNonEssential, 3345);
      expect(result.plannedInvestments, 0);
      expect(result.investmentsLimit, 0);
    } );

    test( 'should have zero limits without revenue', () {
      // Arrange
      final result = distribution();

      // Assert
      expect(result.essentialLimit, 0);
      expect(result.nonEssentialLimit, 0);
      expect(result.investmentsLimit, 0);
    } );
  } );

  group( 'SpendingDistribution.status', () {
    test( 'should be no revenue when the revenue is zero', () {
      // Assert
      expect(distribution(essential: 100).status, isA<StrategyNoRevenue>());
    } );

    test( 'should be over essential with the difference in percentage points', () {
      // Arrange
      final result = distribution(revenue: 100000, essential: 52500, nonEssential: 40000);

      // Act
      final status = result.status;

      // Assert
      // 52.5% is compared as 52 whole points; essential comes first even when the non-essential is also above.
      expect(status, isA<StrategyOverEssential>().having((s) => s.difference, "difference", 200));
    } );

    test( 'should be over essential by one point with 51.2% against a 50% plan', () {
      // Arrange
      final result = distribution(revenue: 100000, essential: 51200);

      // Assert
      expect(result.status, isA<StrategyOverEssential>().having((s) => s.difference, "difference", 100));
    } );

    test( 'should be within when the essential is less than one point above the plan (50.9%)', () {
      // Arrange
      final result = distribution(revenue: 100000, essential: 50900, nonEssential: 30999);

      // Assert
      expect(result.status, isA<StrategyWithin>().having((s) => s.essentialMargin, "essentialMargin", 0));
    } );

    test( 'should compare a strategy with decimals in whole points (33.5% plan is 33 points)', () {
      // Arrange
      const strategy = UserFinancialBalanceEntity(33.5, 33.5, 33);
      final within = distribution(revenue: 100000, essential: 33999, strategy: strategy);
      final over = distribution(revenue: 100000, essential: 34000, strategy: strategy);

      // Assert
      expect(within.status, isA<StrategyWithin>().having((s) => s.essentialMargin, "essentialMargin", 0));
      expect(over.status, isA<StrategyOverEssential>().having((s) => s.difference, "difference", 100));
    } );

    test( 'should truncate the essential margin to whole points', () {
      // Arrange
      final result = distribution(revenue: 100000, essential: 45550);

      // Assert
      expect(result.status, isA<StrategyWithin>().having((s) => s.essentialMargin, "essentialMargin", 500));
    } );

    test( 'should be over essential when the expenses are above the revenue', () {
      // Arrange
      final result = distribution(revenue: 100000, essential: 80000, nonEssential: 40000);

      // Assert
      expect(result.status, isA<StrategyOverEssential>().having((s) => s.difference, "difference", 3000));
    } );

    test( 'should be over non-essential when only the non-essential is above the strategy', () {
      // Arrange
      final result = distribution(revenue: 100000, essential: 50000, nonEssential: 35000);

      // Assert
      expect(result.status, isA<StrategyOverNonEssential>().having((s) => s.difference, "difference", 500));
    } );

    test( 'should be within with zero margin when both groups are exactly at the strategy', () {
      // Arrange
      final result = distribution(revenue: 100000, essential: 50000, nonEssential: 30000);

      // Assert
      expect(result.status, isA<StrategyWithin>().having((s) => s.essentialMargin, "essentialMargin", 0));
    } );

    test( 'should be within with the essential margin', () {
      // Arrange
      final result = distribution(revenue: 1000000, essential: 450000, nonEssential: 250050);

      // Assert
      expect(result.status, isA<StrategyWithin>().having((s) => s.essentialMargin, "essentialMargin", 500));
    } );

    test( 'should be within with the full margin when there is revenue and no expense', () {
      // Assert
      expect(distribution(revenue: 1).status, isA<StrategyWithin>().having((s) => s.essentialMargin, "essentialMargin", 5000));
    } );
  } );

  group( 'SpendingDistribution investments', () {
    test( 'should show the investments as a share of the revenue and take them out of the leftover', () {
      // Arrange
      final result = distribution(revenue: 1000000, essential: 450000, nonEssential: 250000, investments: 150050);

      // Assert
      expect(result.investmentsPercentage, 1500);
      expect(result.leftoverPercentage, 1499);
    } );

    test( 'should have no investments share without revenue', () {
      // Assert
      expect(distribution(investments: 1000).investmentsPercentage, 0);
    } );
  } );
}
