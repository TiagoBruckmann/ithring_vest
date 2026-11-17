/// How the released expenses of a month compare with the user's strategy (e.g. 50/30/20).
/// Percentages and differences use the x100 scale of `CoinFormatter.intToPercentage`
/// (250 = 2.5 percentage points).
sealed class StrategyStatus {
  const StrategyStatus();
}

/// Without revenue in the month the shares of the revenue cannot be calculated.
class StrategyNoRevenue extends StrategyStatus {
  const StrategyNoRevenue();
}

/// Essential expenses are [difference] above the planned share of the revenue.
class StrategyOverEssential extends StrategyStatus {
  final int difference;
  const StrategyOverEssential( this.difference );
}

/// Non-essential expenses are [difference] above the planned share (essential ones are within it).
class StrategyOverNonEssential extends StrategyStatus {
  final int difference;
  const StrategyOverNonEssential( this.difference );
}

/// Every expense group is within the strategy; essential expenses are [essentialMargin] below it.
class StrategyWithin extends StrategyStatus {
  final int essentialMargin;
  const StrategyWithin( this.essentialMargin );
}
