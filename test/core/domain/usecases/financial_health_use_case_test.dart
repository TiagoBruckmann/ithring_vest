import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';

import '../../../helpers/quote_helpers.dart';

/// The score itself is calculated by `FinancialHealthCalculator`; this use case only sums the
/// categories of a month (money in minor units, value x 100).
void main() {
  const useCase = FinancialHealthUseCase();

  CategoryEntity category({
    required int spent,
    int limit = 0,
    bool isRevenue = false,
    bool isEssential = false,
    String coinAcronym = "BRL",
    String id = "id",
  }) {
    return CategoryEntity("${id}_$spent", "name", null, isRevenue, isEssential, limit, spent, 0, 2, coinAcronym: coinAcronym, coinSymbol: "x");
  }

  group( 'CategoryTotals', () {
    test( 'should default to zero totals, no rates and no counters', () {
      // Act
      const create = CategoryTotals.new;
      final totals = create();

      // Assert
      expect(totals.revenue, 0);
      expect(totals.essentialSpent, 0);
      expect(totals.nonEssentialSpent, 0);
      expect(totals.expenses, 0);
      expect(totals.usedRates, isEmpty);
      expect(totals.isPartial, isFalse);
      expect(totals.categoriesCount, 0);
      expect(totals.categoriesWithLimit, 0);
      expect(totals.categoriesWithinLimit, 0);
    } );
  } );

  group( 'FinancialHealthUseCase.categoryTotals', () {
    test( 'should sum revenue, essential and non-essential separately', () {
      // Act
      final totals = useCase.categoryTotals([
        category(spent: 100000, isRevenue: true),
        category(spent: 30000, isEssential: true),
        category(spent: 10000),
      ], userCoinAcronym: "BRL");

      // Assert
      expect(totals.revenue, 100000);
      expect(totals.essentialSpent, 30000);
      expect(totals.nonEssentialSpent, 10000);
      expect(totals.expenses, 40000);
      expect(totals.categoriesCount, 3);
    } );

    test( 'should be all zero without categories', () {
      // Act
      final totals = useCase.categoryTotals(const [], userCoinAcronym: "BRL");

      // Assert
      expect(totals.expenses, 0);
      expect(totals.revenue, 0);
      expect(totals.categoriesCount, 0);
      expect(totals.isPartial, isFalse);
    } );

    test( 'should leave out and flag as partial a category in another currency without quotation', () {
      // Act
      final totals = useCase.categoryTotals([category(spent: 30000, isEssential: true, coinAcronym: "USD")], userCoinAcronym: "BRL");

      // Assert
      expect(totals.essentialSpent, 0);
      expect(totals.isPartial, isTrue);
      expect(totals.categoriesCount, 1);
    } );

    test( 'should treat a category without currency as being in the user currency', () {
      // Act
      final totals = useCase.categoryTotals([
        const CategoryEntity("no_coin", "name", null, false, false, 0, 500, 0, 2),
        const CategoryEntity("blank_coin", "name", null, false, true, 0, 700, 0, 2, coinAcronym: " "),
      ], userCoinAcronym: "BRL");

      // Assert
      expect(totals.nonEssentialSpent, 500);
      expect(totals.essentialSpent, 700);
      expect(totals.isPartial, isFalse);
    } );
  } );

  group( 'FinancialHealthUseCase.categoryTotals budget counters', () {
    test( 'should count the expense categories with limit and expenses, and the ones within the limit', () {
      // Act
      final totals = useCase.categoryTotals([
        category(id: "below", spent: 5000, limit: 10000, isEssential: true),
        category(id: "exact", spent: 10000, limit: 10000),
        category(id: "above", spent: 10001, limit: 10000),
      ], userCoinAcronym: "BRL");

      // Assert
      expect(totals.categoriesWithLimit, 3);
      expect(totals.categoriesWithinLimit, 2);
    } );

    test( 'should not count revenues, categories without limit or without expenses', () {
      // Act
      final totals = useCase.categoryTotals([
        category(id: "revenue", spent: 5000, limit: 10000, isRevenue: true),
        category(id: "no_limit", spent: 5000),
        category(id: "no_expense", spent: 0, limit: 10000),
        category(id: "negative", spent: -10, limit: 10000),
      ], userCoinAcronym: "BRL");

      // Assert
      expect(totals.categoriesCount, 4);
      expect(totals.categoriesWithLimit, 0);
      expect(totals.categoriesWithinLimit, 0);
    } );

    test( 'should compare the limit in the category own currency, even without quotation', () {
      // Act
      final totals = useCase.categoryTotals([
        category(id: "usd_within", spent: 100, limit: 200, coinAcronym: "USD"),
        category(id: "usd_above", spent: 300, limit: 200, coinAcronym: "USD"),
      ], userCoinAcronym: "BRL");

      // Assert
      expect(totals.categoriesWithLimit, 2);
      expect(totals.categoriesWithinLimit, 1);
      expect(totals.nonEssentialSpent, 0);
      expect(totals.isPartial, isTrue);
    } );
  } );

  group( 'FinancialHealthUseCase.categoryTotals with quotations', () {
    final quotes = QuoteSnapshot(rates: [buildRate("USD", "BRL", "5.25")], updatedAt: quoteTime);

    test( 'should convert the categories in another currency and list the rates used', () {
      // Act
      final totals = useCase.categoryTotals([
        category(spent: 100000, isRevenue: true),
        category(spent: 10000, isEssential: true, coinAcronym: "USD"),
        category(spent: 2000, coinAcronym: "USD"),
        const CategoryEntity("no_coin", "name", null, false, false, 0, 500, 0, 2),
      ], userCoinAcronym: "BRL", quotes: quotes);

      // Assert: USD 100.00 x 5.25 = R$ 525,00; USD 20.00 x 5.25 = R$ 105,00.
      expect(totals.revenue, 100000);
      expect(totals.essentialSpent, 52500);
      expect(totals.nonEssentialSpent, 10500 + 500);
      expect(totals.usedRates, [buildRate("USD", "BRL", "5.25")]);
      expect(totals.isPartial, isFalse);
    } );

    test( 'should leave out and flag as partial a currency without rate', () {
      // Act
      final totals = useCase.categoryTotals([
        category(spent: 10000, isEssential: true, coinAcronym: "USD"),
        category(spent: 10000, isEssential: true, coinAcronym: "EUR"),
      ], userCoinAcronym: "BRL", quotes: quotes);

      // Assert
      expect(totals.essentialSpent, 52500);
      expect(totals.usedRates.map((rate) => rate.pair), ["USD-BRL"]);
      expect(totals.isPartial, isTrue);
    } );

    test( 'should not list any rate when everything is in the user currency', () {
      // Act
      final totals = useCase.categoryTotals([category(spent: 100, isRevenue: true)], userCoinAcronym: "BRL", quotes: quotes);

      // Assert
      expect(totals.usedRates, isEmpty);
      expect(totals.isPartial, isFalse);
    } );
  } );

  test( 'should be creatable at runtime (DI builds it with a non-const call)', () {
    // Tear-off: a const constructor call is not counted as executed by the coverage.
    const create = FinancialHealthUseCase.new;
    expect( create(), isA<FinancialHealthUseCase>() );
  } );
}
