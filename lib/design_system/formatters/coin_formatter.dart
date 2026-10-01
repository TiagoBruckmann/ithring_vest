import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:ithring_vest/session.dart';

class CoinFormatter {

  String doubleToCoin( double value, { String? leftSymbol, String? thousandSeparator, String? decimalSeparator } ) {
    return MoneyMaskedTextController(
      leftSymbol: "${leftSymbol ?? Session.user.coinSymbol} ",
      initialValue: value,
      thousandSeparator: thousandSeparator ?? Session.user.thousandSeparator,
      decimalSeparator: decimalSeparator ?? Session.user.decimalSeparator,
    ).text;
  }

  String doubleToPercentage( double value, { int precision = 2 }) {
    return MoneyMaskedTextController(
      initialValue: value,
      decimalSeparator: ( precision == 2 ) ? "." : "",
      rightSymbol: "%",
      precision: precision,
    ).text;
  }

  double coinToDouble( String value ) {
    String cleanValue;
    if ( value.contains(",") ) {
      cleanValue = value.replaceAll(RegExp(r'[^\d,]'), "").replaceAll(",", ".");
    } else {
      cleanValue = value.replaceAll(RegExp(r'[^\d.]'), "");
    }
    return double.tryParse(cleanValue) ?? 0.0;
  }

}
