import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';

/// Monthly category totals (minor units) in the user's currency.
class CategoryTotals {
  final int revenue, essentialSpent, nonEssentialSpent;

  /// Quotations used to convert categories in other currencies.
  final List<ExchangeRateEntity> usedRates;

  /// True when some category in another currency was left out (no quotation for it).
  final bool isPartial;

  const CategoryTotals({ this.revenue = 0, this.essentialSpent = 0, this.nonEssentialSpent = 0, this.usedRates = const [], this.isPartial = false });

  int get expenses => essentialSpent + nonEssentialSpent;
}

/// Financial health score, always calculated in the app and never persisted.
///
/// Every indicator is a "pressure" percentage from 0 to 100 (higher is worse):
/// essential and non-essential consumption of the limits, and the emergency reserve deficit
/// (`100 - coverage%`). The overall percentage is their average.
/// Formula, weights and ranges are still open in docs/product-context.md.
@injectable
class FinancialHealthUseCase {

  const FinancialHealthUseCase();

  static const String good = "good";
  static const String rightWay = "right_way";
  static const String badScore = "bad_score";

  /// Sums the categories in the user's currency (or without a currency of their own) and the
  /// ones in other currencies that [quotes] can convert; the others are left out ([CategoryTotals.isPartial]).
  CategoryTotals categoryTotals( List<CategoryEntity> categories, { required String userCoinAcronym, QuoteSnapshot quotes = const QuoteSnapshot.empty() }) {
    int revenue = 0;
    int essentialSpent = 0;
    int nonEssentialSpent = 0;
    bool isPartial = false;
    final Map<String, ExchangeRateEntity> usedRates = {};

    for ( final category in categories ) {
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
    );
  }

  /// Share of the planned limit already spent. Limits come from the user's financial balance
  /// (e.g. 50 means 50% of the revenue).
  double essentialPercentage( CategoryTotals totals, UserEntity user ) {
    return _consumption(totals.essentialSpent, _limit(totals.revenue, user.financialBalance.essentialExpenses));
  }

  double nonEssentialPercentage( CategoryTotals totals, UserEntity user ) {
    return _consumption(totals.nonEssentialSpent, _limit(totals.revenue, user.financialBalance.nonEssentialExpenses));
  }

  UserFinancialHealth calculate({
    required UserEntity user,
    required CategoryTotals totals,
    required AccountEntity? emergencyReserve,
    QuoteSnapshot quotes = const QuoteSnapshot.empty(),
  }) {
    final essential = essentialPercentage(totals, user);
    final nonEssential = nonEssentialPercentage(totals, user);

    final suggestedReserve = totals.essentialSpent * user.settings.qtdMonthsEmergencyReserve;
    final hasReserve = emergencyReserve != null;

    // A reserve in another currency is compared only when the quotation converts it.
    final convertedReserve = ( emergencyReserve == null )
        ? 0
        : quotes.convert(emergencyReserve.valueInCents, from: emergencyReserve.coinAcronym ?? "", to: user.coinAcronym);
    final isComparableReserve = convertedReserve != null;
    final reserveAmount = convertedReserve ?? 0;

    final List<double> indicators = [
      essential.clamp(0, 100).toDouble(),
      nonEssential.clamp(0, 100).toDouble(),
    ];

    if ( isComparableReserve ) {
      final coverage = ( suggestedReserve <= 0 ) ? 100.0 : reserveAmount * 100 / suggestedReserve;
      indicators.add(( 100 - coverage ).clamp(0, 100).toDouble());
    }

    final average = ( indicators.reduce((a, b) => a + b) / indicators.length ).round();

    String name = good;
    if ( average > 80 ) {
      name = badScore;
    } else if ( average > 50 ) {
      name = rightWay;
    }

    return UserFinancialHealth(
      name,
      average,
      detailedMessage: _detailedMessage(
        essential: essential,
        nonEssential: nonEssential,
        totals: totals,
        hasReserve: hasReserve,
        isReserveEnough: !isComparableReserve || reserveAmount >= suggestedReserve,
      ),
    );
  }

  String? _detailedMessage({
    required double essential,
    required double nonEssential,
    required CategoryTotals totals,
    required bool hasReserve,
    required bool isReserveEnough,
  }) {
    final isExpendingMoreThanSalary = totals.expenses > 0 && totals.expenses >= totals.revenue;

    if ( essential >= 100 ) {
      return "over_essential_expenses";
    }

    if ( nonEssential >= 100 ) {
      return "over_non_essential_expenses";
    }

    if ( isExpendingMoreThanSalary && !hasReserve ) {
      return "expend_more_than_salary_without_reserve";
    }

    if ( !hasReserve ) {
      return "no_emergency_reserve";
    }

    if ( !isReserveEnough ) {
      return "emergency_reserve_not_enough";
    }

    if ( isExpendingMoreThanSalary ) {
      return "expend_more_than_salary";
    }

    return null;
  }

  int _limit( int revenue, num percentage ) => ( revenue * percentage / 100 ).floor();

  double _consumption( int spent, int limit ) {
    if ( limit <= 0 ) {
      return spent > 0 ? 100 : 0;
    }

    return spent * 100 / limit;
  }

}
