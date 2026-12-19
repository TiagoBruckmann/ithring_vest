import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';

/// Monthly category totals (minor units) in the user's currency.
class CategoryTotals {
  final int revenue, essentialSpent, nonEssentialSpent;

  /// Quotations used to convert categories in other currencies.
  final List<ExchangeRateEntity> usedRates;

  /// True when some category in another currency was left out (no quotation for it).
  final bool isPartial;

  /// Category documents of the month and the expense categories with a limit and expenses (and
  /// how many of them stayed within the limit). Counted in each category's own currency, so no
  /// quotation is needed.
  final int categoriesCount, categoriesWithLimit, categoriesWithinLimit;

  const CategoryTotals({
    this.revenue = 0,
    this.essentialSpent = 0,
    this.nonEssentialSpent = 0,
    this.usedRates = const [],
    this.isPartial = false,
    this.categoriesCount = 0,
    this.categoriesWithLimit = 0,
    this.categoriesWithinLimit = 0,
  });

  int get expenses => essentialSpent + nonEssentialSpent;
}

/// Totals of the categories used by the analysis and by the financial health
/// (docs/financial-health-engine.md; the score itself is calculated by `FinancialHealthCalculator`).
@injectable
class FinancialHealthUseCase {

  const FinancialHealthUseCase();

  /// Sums the categories in the user's currency (or without a currency of their own) and the
  /// ones in other currencies that [quotes] can convert; the others are left out ([CategoryTotals.isPartial]).
  CategoryTotals categoryTotals( List<CategoryEntity> categories, { required String userCoinAcronym, QuoteSnapshot quotes = const QuoteSnapshot.empty() }) {
    int revenue = 0;
    int essentialSpent = 0;
    int nonEssentialSpent = 0;
    int withLimit = 0;
    int withinLimit = 0;
    bool isPartial = false;
    final Map<String, ExchangeRateEntity> usedRates = {};

    for ( final category in categories ) {
      if ( !category.isRevenue && category.valueLimit > 0 && category.valueSpent > 0 ) {
        withLimit++;
        if ( category.valueSpent <= category.valueLimit ) {
          withinLimit++;
        }
      }

      final coinAcronym = ( category.hasOwnCoin ) ? ( category.coinAcronym ?? "" ) : userCoinAcronym;
      final value = quotes.convert(category.valueSpent, from: coinAcronym, to: userCoinAcronym);
      if ( value == null ) {
        isPartial = true;
        continue;
      }

      final rate = quotes.rate(coinAcronym, userCoinAcronym);
      if ( rate != null ) {
        usedRates[rate.pair] = rate;
      }

      if ( category.isRevenue ) {
        revenue += value;
      } else if ( category.isEssentialExpense ) {
        essentialSpent += value;
      } else {
        nonEssentialSpent += value;
      }
    }

    return CategoryTotals(
      revenue: revenue,
      essentialSpent: essentialSpent,
      nonEssentialSpent: nonEssentialSpent,
      usedRates: usedRates.values.toList(),
      isPartial: isPartial,
      categoriesCount: categories.length,
      categoriesWithLimit: withLimit,
      categoriesWithinLimit: withinLimit,
    );
  }

}
