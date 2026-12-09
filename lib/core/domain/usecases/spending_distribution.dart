import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/strategy_status.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';

/// Distribution of what was released in a month as shares of the revenue, compared with the
/// user's strategy ([UserFinancialBalanceEntity], percentages of the revenue). The released values
/// may diverge from the strategy: this is what the analysis shows.
///
/// Every percentage uses the x100 scale of `CoinFormatter.intToPercentage` (5000 = 50%) and is
/// calculated with integer math, truncating like the rest of the money rules.
class SpendingDistribution {
  final MonthlySummaryEntity summary;
  final UserFinancialBalanceEntity strategy;

  const SpendingDistribution( this.summary, this.strategy );

  bool get hasRevenue => summary.revenue > 0;

  int get essentialPercentage => _share(summary.essentialSpent);

  int get nonEssentialPercentage => _share(summary.nonEssentialSpent);

  int get investmentsPercentage => _share(summary.investments);

  int get leftoverPercentage => _share(summary.leftover);

  int get plannedEssential => _planned(strategy.essentialExpenses);

  int get plannedNonEssential => _planned(strategy.nonEssentialExpenses);

  int get plannedInvestments => _planned(strategy.investments);

  /// Limits of the month in minor units: the revenue times the planned share.
  int get essentialLimit => _limit(plannedEssential);

  int get nonEssentialLimit => _limit(plannedNonEssential);

  int get investmentsLimit => _limit(plannedInvestments);

  /// The first expense group above the strategy (essential before non-essential). Compared in
  /// whole percentage points (truncated), the precision shown to the user: less than 1 point above
  /// the strategy is still within it.
  StrategyStatus get status {
    if ( !hasRevenue ) {
      return const StrategyNoRevenue();
    }

    final essential = _wholePoints(essentialPercentage);
    final nonEssential = _wholePoints(nonEssentialPercentage);
    final essentialPlan = _wholePoints(plannedEssential);
    final nonEssentialPlan = _wholePoints(plannedNonEssential);

    if ( essential > essentialPlan ) {
      return StrategyOverEssential(essential - essentialPlan);
    }

    if ( nonEssential > nonEssentialPlan ) {
      return StrategyOverNonEssential(nonEssential - nonEssentialPlan);
    }

    return StrategyWithin(essentialPlan - essential);
  }

  int _wholePoints( int percentage ) => ( percentage ~/ 100 ) * 100;

  int _share( int value ) {
    if ( !hasRevenue ) {
      return 0;
    }

    return _multiplyDivide(value, 10000, summary.revenue);
  }

  int _planned( num percentage ) => ( percentage * 100 ).round();

  int _limit( int planned ) => _multiplyDivide(summary.revenue, planned, 10000);

  /// `a * b ~/ c` without overflow: monthly totals add up many categories, so `a * b` may not fit in
  /// 64 bits even when every single value is below `CoinFormatter.maxAmountInCents`.
  int _multiplyDivide( int a, int b, int c ) => ( BigInt.from(a) * BigInt.from(b) ~/ BigInt.from(c) ).toInt();
}
