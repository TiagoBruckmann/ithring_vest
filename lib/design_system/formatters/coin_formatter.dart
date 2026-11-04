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

  double maskToDouble( String value ) {
    final parsedValue = _removeMask(value);
    return double.tryParse(parsedValue) ?? 0.0;
  }

  int maskToInt( String value ) {
    final parsedValue = _removeMask(value);
    return doubleToInt(double.tryParse(parsedValue) ?? 0.0);
  }

  int doubleToInt( double value ) {
    return ( value * _defaultMinorUnitDivisor ).toInt();
  }

  double intToDouble( int value, { int divisor = _defaultMinorUnitDivisor } ) {
    if ( divisor <= 0 ) {
      return value.toDouble();
    }

    return value / divisor;
  }

  double stringToDouble( String value ) {
    final parsedValue = _removeMask(value);
    return double.tryParse(parsedValue) ?? 0.0;
  }

  double percentageToDouble( int value ) {
    final percentage = intToDouble(value);
    return percentage / 100;
  }

  String percentageMathOperationToMask( String valueLimit, String spent ) {
    return _percentageMask(percentageMathOperation(intToDouble(maskToInt(valueLimit)), intToDouble(maskToInt(spent))));
  }

  double percentageMathOperation( double valueLimit, double spent ) {
    final rest = valueLimit - spent;
    double percentageEssential = double.parse((( rest / valueLimit - 1) * 100).toString().replaceAll("-", ""));
    if ( percentageEssential.isNaN || percentageEssential.isInfinite ) {
      percentageEssential = 0;
    }

    return percentageEssential;
  }

  String _coinMask( double value, { String? leftSymbol, String? thousandSeparator, String? decimalSeparator, int? decimalPlaces }) {
    return MoneyMaskedTextController(
      leftSymbol: "${leftSymbol ?? Session.user.coinSymbol} ",
      initialValue: value,
      thousandSeparator: thousandSeparator ?? Session.user.thousandSeparator,
      decimalSeparator: decimalSeparator ?? Session.user.decimalSeparator,
      precision: decimalPlaces ?? 2,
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

  String _removeMask( String value ) {
    if ( value.contains(",") ) {
      return value.replaceAll(RegExp(r'[^\d,]'), "").replaceAll(",", ".");
    } else {
      return value.replaceAll(RegExp(r'[^\d.]'), "");
    }
  }

}
