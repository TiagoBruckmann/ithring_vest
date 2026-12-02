import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';

/// Totals of one budget month (minor units, in the user's currency [coinAcronym]), taken from what
/// was actually released: the `value_spent` of the categories of the month and the investment
/// releases of the month.
class MonthlySummaryEntity extends Equatable {
  /// Budget month (local), `yyyy-MM`.
  final String monthKey;
  final int revenue, essentialSpent, nonEssentialSpent;

  /// Net value invested in the month (purchases minus sales, never negative).
  final int investments;
  final String coinAcronym;

  /// Quotations used to convert the categories and investments in other currencies: the current
  /// one for the current month, the closing rate of the month for the past ones.
  final List<ExchangeRateEntity> exchangeRates;

  /// True when some category or investment in another currency was left out (no quotation for it).
  final bool isPartial;

  const MonthlySummaryEntity({
    required this.monthKey,
    required this.revenue,
    required this.essentialSpent,
    required this.nonEssentialSpent,
    required this.coinAcronym,
    this.investments = 0,
    this.exchangeRates = const [],
    this.isPartial = false,
  });

  int get expenses => essentialSpent + nonEssentialSpent;

  /// What is left of the revenue after the expenses and the investments (never negative).
  int get leftover {
    final value = revenue - expenses - investments;
    return ( value > 0 ) ? value : 0;
  }

  /// Total shown in the distribution chart (expenses, investments and the leftover).
  int get total => expenses + investments + leftover;

  @override
  String toString() => "MonthlySummaryEntity($monthKey, $coinAcronym)";

  @override
  List<Object?> get props => [monthKey, revenue, essentialSpent, nonEssentialSpent, investments, coinAcronym, exchangeRates, isPartial];
}
