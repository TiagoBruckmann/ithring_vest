import 'package:equatable/equatable.dart';

/// Totals of one budget month (minor units, in the user's currency [coinAcronym]), taken from the
/// `value_spent` of the categories of the month, i.e. from what was actually released.
class MonthlySummaryEntity extends Equatable {
  /// Budget month (local), `yyyy-MM`.
  final String monthKey;
  final int revenue, essentialSpent, nonEssentialSpent;
  final String coinAcronym;

  const MonthlySummaryEntity({
    required this.monthKey,
    required this.revenue,
    required this.essentialSpent,
    required this.nonEssentialSpent,
    required this.coinAcronym,
  });

  int get expenses => essentialSpent + nonEssentialSpent;

  /// What is left of the revenue after the expenses (never negative).
  int get leftover {
    final value = revenue - expenses;
    return ( value > 0 ) ? value : 0;
  }

  /// Total shown in the distribution chart (expenses plus the leftover).
  int get total => expenses + leftover;

  @override
  String toString() => "MonthlySummaryEntity($monthKey, $coinAcronym)";

  @override
  List<Object?> get props => [monthKey, revenue, essentialSpent, nonEssentialSpent, coinAcronym];
}
