import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:ithring_vest/session.dart';

class CoinFormatter {
  static const int _defaultMinorUnitDivisor = 100;

  String intToCoin( int value, { String? leftSymbol, String? thousandSeparator, String? decimalSeparator, int? decimalPlaces }) {
    return _coinMask(intToDouble(value), leftSymbol: leftSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator, decimalPlaces: decimalPlaces);
  }

  String doubleToCoin( double value, { String? leftSymbol, String? thousandSeparator, String? decimalSeparator, int? decimalPlaces }) {
    return _coinMask(value, leftSymbol: leftSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator, decimalPlaces: decimalPlaces);
  }

  String intToPercentage( int value, { int precision = 2 }) {
    return _percentageMask(intToDouble(value), precision: precision);
  }

  /// Parses a masked value. When [thousandSeparator] and [decimalSeparator] are informed,
  /// they are used to read the value; otherwise any `,` is treated as the decimal separator (BRL).
  double maskToDouble( String value, { String? thousandSeparator, String? decimalSeparator }) {
    final parsedValue = _removeMask(value, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator);
    return double.tryParse(parsedValue) ?? 0.0;
  }

  int maskToInt( String value, { String? thousandSeparator, String? decimalSeparator }) {
    return _decimalStringToInt(_removeMask(value, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator));
  }

  /// Truncates (does not round) — current product rule.
  /// Goes through the decimal text so binary floating point errors are not truncated
  /// (19.99 * 100 is 1998.9999... as a double).
  int doubleToInt( double value ) {
    if ( value.isNaN || value.isInfinite ) {
      return 0;
    }

    return _decimalStringToInt(value.toStringAsFixed(6));
  }

  /// Converts a decimal text ("1234.5") to minor units (123450) using only integer math.
  /// Digits beyond the second decimal place are truncated.
  int _decimalStringToInt( String value ) {
    final isNegative = value.startsWith("-");
    final parts = ( isNegative ? value.substring(1) : value ).split(".");
    if ( parts.isEmpty || parts.length > 2 ) {
      return 0;
    }

    final integerPart = int.tryParse(parts.first.isEmpty ? "0" : parts.first);
    if ( integerPart == null ) {
      return 0;
    }

    final fraction = ( parts.length == 2 ) ? "${parts.last}00".substring(0, 2) : "00";
    final cents = int.tryParse(fraction) ?? 0;

    final result = integerPart * _defaultMinorUnitDivisor + cents;
    return isNegative ? -result : result;
  }

  double intToDouble( int value, { int divisor = _defaultMinorUnitDivisor } ) {
    if ( divisor <= 0 ) {
      return value.toDouble();
    }

    return value / divisor;
  }

  double stringToDouble( String value, { String? thousandSeparator, String? decimalSeparator }) {
    return maskToDouble(value, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator);
  }

  double percentageToDouble( int value ) {
    final percentage = intToDouble(value);
    return percentage / 100;
  }

  /// Returns how much of [valueLimit] was consumed by [spent], in percent (always positive).
  double percentageMathOperation( double valueLimit, double spent ) {
    if ( valueLimit <= 0 ) {
      return 0;
    }

    final percentage = ( spent / valueLimit * 100 ).abs();
    if ( percentage.isNaN || percentage.isInfinite ) {
      return 0;
    }

    return percentage;
  }

  String _coinMask( double value, { String? leftSymbol, String? thousandSeparator, String? decimalSeparator, int? decimalPlaces }) {
    final precision = decimalPlaces ?? 2;

    return MoneyMaskedTextController(
      leftSymbol: "${leftSymbol ?? Session.user.coinSymbol} ",
      initialValue: value,
      thousandSeparator: thousandSeparator ?? Session.user.thousandSeparator,
      // Without decimal places (e.g. JPY) the mask would end with a dangling separator ("1,000.").
      decimalSeparator: ( precision == 0 ) ? "" : decimalSeparator ?? Session.user.decimalSeparator,
      precision: precision,
    ).text;
  }

  String _percentageMask( double value, { int precision = 2 }) {
    return MoneyMaskedTextController(
      initialValue: value,
      decimalSeparator: ( precision == 2 ) ? "." : "",
      rightSymbol: "%",
      precision: precision,
    ).text;
  }

  bool _hasLeadingDecimalSeparator( String value, int firstDigit, String? decimalSeparator ) {
    if ( firstDigit == 0 ) {
      return false;
    }

    final previous = value[firstDigit - 1];
    final isDecimalSeparator = ( decimalSeparator != null && decimalSeparator.isNotEmpty )
        ? previous == decimalSeparator
        : previous == "," || previous == ".";
    if ( !isDecimalSeparator ) {
      return false;
    }

    return firstDigit == 1 || value[firstDigit - 2].trim().isEmpty;
  }

  String _removeMask( String value, { String? thousandSeparator, String? decimalSeparator }) {
    final firstDigit = value.indexOf(RegExp(r'\d'));
    if ( firstDigit.isNegative ) {
      return "";
    }

    // Ignores the currency symbol, which may contain separator characters (e.g. "S/."), but keeps a
    // leading decimal separator (".5" is 0.50, not 5.00) when it starts the text or follows a space.
    final start = _hasLeadingDecimalSeparator(value, firstDigit, decimalSeparator) ? firstDigit - 1 : firstDigit;
    String number = value.substring(start);

    if ( decimalSeparator != null && decimalSeparator.isNotEmpty ) {
      if ( thousandSeparator != null && thousandSeparator.isNotEmpty ) {
        number = number.replaceAll(thousandSeparator, "");
      }

      return number
          .replaceAll(RegExp('[^0-9${RegExp.escape(decimalSeparator)}]'), "")
          .replaceAll(decimalSeparator, ".");
    }

    if ( number.contains(",") ) {
      return number.replaceAll(RegExp(r'[^\d,]'), "").replaceAll(",", ".");
    }

    return number.replaceAll(RegExp(r'[^\d.]'), "");
  }

}
