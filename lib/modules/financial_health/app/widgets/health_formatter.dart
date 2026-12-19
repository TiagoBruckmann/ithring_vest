import 'package:flutter/widgets.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/session.dart';

/// Display helpers of the financial health screens (no rule here: the values come ready from the
/// domain, in the x100 scale).
abstract final class HealthFormatter {

  /// Whole points (0–100) of a score in the x100 scale.
  static int points( int score ) => ( score + 50 ) ~/ 100;

  /// Measured value of a calculated indicator ("80%", "2,5 meses", "3 classes"); null when it
  /// has no value to show (e.g. the planning criteria, already shown as the score).
  static String? indicatorValue( BuildContext context, IndicatorResultEntity indicator ) {
    final value = indicator.value;
    if ( value == null || !indicator.isCalculated ) {
      return null;
    }

    return switch ( indicator.indicator ) {
      FinancialHealthIndicatorEnum.reserveCoverage => FlutterI18n.translate(
        context,
        "pages.financial_health.value.months",
        translationParams: { "value": _oneDecimal(value) },
      ),
      FinancialHealthIndicatorEnum.diversification => FlutterI18n.translate(
        context,
        "pages.financial_health.value.classes",
        translationParams: { "value": "${value ~/ 100}" },
      ),
      FinancialHealthIndicatorEnum.longTermPlanning => null,
      _ => Session.coinFormatter.intToPercentage(value, precision: 0),
    };
  }

  /// 250 (x100 scale) -> "2,5" with the user's decimal separator.
  static String _oneDecimal( int value ) {
    final separator = Session.user.decimalSeparator.isEmpty ? "," : Session.user.decimalSeparator;
    final tenths = ( value.abs() % 100 ) ~/ 10;
    return ( tenths == 0 ) ? "${value ~/ 100}" : "${value ~/ 100}$separator$tenths";
  }

  /// "Mai" for the month axis of the chart.
  static String shortMonthName( BuildContext context, String monthKey ) {
    final name = FlutterI18n.translate(context, "shared.months.${int.parse(monthKey.split("-").last)}");
    return ( name.length > 3 ) ? name.substring(0, 3) : name;
  }
}
