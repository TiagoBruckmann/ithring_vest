import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';

/// Net value invested in a month (purchases minus sales), in the user's currency, never negative.
class InvestmentTotals {
  final int invested;

  /// Quotations used to convert investments paid in other currencies.
  final List<ExchangeRateEntity> usedRates;

  /// True when some investment in another currency was left out (no quotation for it).
  final bool isPartial;

  const InvestmentTotals({ this.invested = 0, this.usedRates = const [], this.isPartial = false });
}
