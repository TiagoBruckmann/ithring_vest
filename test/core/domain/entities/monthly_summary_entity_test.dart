import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';

void main() {
  MonthlySummaryEntity summary( { int revenue = 0, int essential = 0, int nonEssential = 0, int investments = 0, String coin = "BRL" } ) {
    return MonthlySummaryEntity(
      monthKey: "2026-05",
      revenue: revenue,
      essentialSpent: essential,
      nonEssentialSpent: nonEssential,
      investments: investments,
      coinAcronym: coin,
    );
  }

  group( 'MonthlySummaryEntity', () {
    test( 'should sum the essential and non-essential expenses', () {
      // Arrange
      final entity = summary(revenue: 1000000, essential: 450000, nonEssential: 250050);

      // Assert
      expect(entity.expenses, 700050);
    } );

    test( 'should keep the leftover of the revenue and include it in the total', () {
      // Arrange
      final entity = summary(revenue: 1000000, essential: 450000, nonEssential: 250050);

      // Assert
      expect(entity.leftover, 299950);
      expect(entity.total, 1000000);
    } );

    test( 'should never have a negative leftover when the expenses are above the revenue', () {
      // Arrange
      final entity = summary(revenue: 100000, essential: 150000, nonEssential: 20000);

      // Assert
      expect(entity.leftover, 0);
      expect(entity.total, 170000);
    } );

    test( 'should have zero leftover when the expenses are exactly the revenue', () {
      // Arrange
      final entity = summary(revenue: 100000, essential: 60000, nonEssential: 40000);

      // Assert
      expect(entity.leftover, 0);
      expect(entity.total, 100000);
    } );

    test( 'should be all zero without revenue and expenses', () {
      // Arrange
      final entity = summary();

      // Assert
      expect(entity.expenses, 0);
      expect(entity.leftover, 0);
      expect(entity.total, 0);
    } );

    test( 'should handle the maximum amount without overflow', () {
      // Arrange
      const max = 99999999999999;
      final entity = summary(revenue: max, essential: max, nonEssential: max);

      // Assert
      expect(entity.expenses, max * 2);
      expect(entity.leftover, 0);
    } );

    test( 'should compare by value, including the currency', () {
      // Assert
      expect(summary(revenue: 10), summary(revenue: 10));
      expect(summary(revenue: 10), isNot(summary(revenue: 10, coin: "USD")));
    } );

    test( 'should take the investments out of the leftover and include them in the total', () {
      // Arrange
      final entity = summary(revenue: 1000000, essential: 450000, nonEssential: 250000, investments: 200000);

      // Assert
      expect(entity.leftover, 100000);
      expect(entity.total, 1000000);
      expect(summary(revenue: 1000000, investments: 1200000).leftover, 0);
      expect(summary(revenue: 10, investments: 1), isNot(summary(revenue: 10)));
    } );

    test( 'should default the financial health counters to no data', () {
      // Arrange
      final entity = summary(revenue: 1000);

      // Assert
      expect(entity.categoriesCount, 0);
      expect(entity.categoriesWithLimit, 0);
      expect(entity.categoriesWithinLimit, 0);
      expect(entity.hasReleases, isFalse);
      expect(entity.hasData, isFalse);
    } );

    test( 'should have data only when the month has category documents', () {
      // Arrange
      MonthlySummaryEntity withCounters( int count, { int withLimit = 0, int withinLimit = 0, bool hasReleases = false } ) {
        return MonthlySummaryEntity(
          monthKey: "2026-05",
          revenue: 0,
          essentialSpent: 0,
          nonEssentialSpent: 0,
          coinAcronym: "BRL",
          categoriesCount: count,
          categoriesWithLimit: withLimit,
          categoriesWithinLimit: withinLimit,
          hasReleases: hasReleases,
        );
      }

      // Act
      final entity = withCounters(4, withLimit: 3, withinLimit: 2, hasReleases: true);

      // Assert
      expect(entity.hasData, isTrue);
      expect(entity.categoriesWithLimit, 3);
      expect(entity.categoriesWithinLimit, 2);
      expect(entity.hasReleases, isTrue);
      expect(withCounters(1).hasData, isTrue);
      expect(withCounters(0).hasData, isFalse);
      expect(entity, isNot(withCounters(4, withLimit: 3, withinLimit: 1, hasReleases: true)));
      expect(entity, isNot(withCounters(4, withLimit: 3, withinLimit: 2)));
      expect(entity, isNot(withCounters(5, withLimit: 3, withinLimit: 2, hasReleases: true)));
    } );

    test( 'should not expose the amounts in toString', () {
      // Arrange
      final entity = summary(revenue: 123456);

      // Assert
      expect(entity.toString(), "MonthlySummaryEntity(2026-05, BRL)");
      expect(entity.toString(), isNot(contains("123456")));
    } );
  } );
}
