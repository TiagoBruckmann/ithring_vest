import 'package:flutter/widgets.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/session.dart';

/// Display helpers of the analysis. Every value of the analysis is in the user's currency.
abstract final class AnalysisFormatter {
  static String money( int value, UserEntity user ) {
    return Session.coinFormatter.intToCoin(
      value,
      leftSymbol: user.coinSymbol,
      thousandSeparator: user.thousandSeparator,
      decimalSeparator: user.decimalSeparator,
      decimalPlaces: user.decimalPlaces,
    );
  }

  /// [value] in the x100 scale (5000 = 50%), shown without decimals.
  static String percentage( int value ) => Session.coinFormatter.intToPercentage(value, precision: 0);

  /// "Maio" for [monthKey] `2026-05`; the year is added when it is not the year of [currentMonthKey].
  static String monthName( BuildContext context, String monthKey, { required String currentMonthKey }) {
    final parts = monthKey.split("-");
    final name = FlutterI18n.translate(context, "shared.months.${int.parse(parts.last)}");
    if ( parts.first == currentMonthKey.split("-").first ) {
      return name;
    }

    return "$name ${parts.first}";
  }

  /// "Mai" for the month axis of the chart.
  static String shortMonthName( BuildContext context, String monthKey ) {
    final name = FlutterI18n.translate(context, "shared.months.${int.parse(monthKey.split("-").last)}");
    return ( name.length > 3 ) ? name.substring(0, 3) : name;
  }
}
