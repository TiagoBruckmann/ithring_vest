import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';

import 'user_fixtures.dart';

/// Totals of a month in BRL minor units (value x 100).
MonthlySummaryEntity buildSummary( String monthKey, { int revenue = 1000000, int essential = 450000, int nonEssential = 250000, int investments = 0, bool isInvestmentsMissing = false } ) {
  return MonthlySummaryEntity(
    monthKey: monthKey,
    revenue: revenue,
    essentialSpent: essential,
    nonEssentialSpent: nonEssential,
    investments: investments,
    coinAcronym: "BRL",
    isInvestmentsMissing: isInvestmentsMissing,
  );
}

SpendingDistribution buildDistribution(
  String monthKey, {
  int revenue = 1000000,
  int essential = 450000,
  int nonEssential = 250000,
  int investments = 0,
  bool isInvestmentsMissing = false,
  UserFinancialBalanceEntity? strategy,
} ) {
  return SpendingDistribution(
    buildSummary(monthKey, revenue: revenue, essential: essential, nonEssential: nonEssential, investments: investments, isInvestmentsMissing: isInvestmentsMissing),
    strategy ?? UserFinancialBalanceEntity.default503020(),
  );
}

/// Past months of the analysis when "now" is November 2026 (`releaseNow`), oldest first.
/// July has no revenue (a gap in the evolution chart) and October goes above the strategy.
List<MonthlySummaryEntity> sampleAnalysisPastMonths() {
  return [
    buildSummary("2026-06", revenue: 800000, essential: 400000, nonEssential: 200000),
    buildSummary("2026-07", revenue: 0, essential: 100000, nonEssential: 0),
    buildSummary("2026-08", revenue: 900000, nonEssential: 300000),
    buildSummary("2026-09", essential: 500000),
    buildSummary("2026-10", essential: 620000, nonEssential: 300000),
  ];
}

/// The default BRL user ([buildUser]) with the informed strategy.
UserEntity buildUserWithStrategy( UserFinancialBalanceEntity strategy ) {
  final user = buildUser();
  return UserEntity(
    id: user.id,
    photoUrl: user.photoUrl,
    name: user.name,
    email: user.email,
    coinAcronym: user.coinAcronym,
    coinSymbol: user.coinSymbol,
    thousandSeparator: user.thousandSeparator,
    decimalSeparator: user.decimalSeparator,
    decimalPlaces: user.decimalPlaces,
    createdAt: user.createdAt,
    stepMissing: user.stepMissing,
    financialBalance: strategy,
    settings: user.settings,
    oldBalance: user.oldBalance,
    isRegisterFinished: user.isRegisterFinished,
  );
}
