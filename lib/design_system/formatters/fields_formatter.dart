import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:ithring_vest/session.dart';

class FieldsFormatter {

  MoneyMaskedTextController moneyController( double value, { String? leftSymbol, String? thousandSeparator, String? decimalSeparator, int? precision }) {
    final decimalPlaces = precision ?? 2;

    return MoneyMaskedTextController(
      leftSymbol: "${leftSymbol ?? Session.user.coinSymbol} ",
      initialValue: value,
      thousandSeparator: thousandSeparator ?? Session.user.thousandSeparator,
      // Without decimal places (e.g. JPY) the mask would end with a dangling separator.
      decimalSeparator: ( decimalPlaces == 0 ) ? "" : decimalSeparator ?? Session.user.decimalSeparator,
      precision: decimalPlaces,
    );
  }

  MoneyMaskedTextController qtdStockController( double value, { String decimalSeparator = "." }) {
    return MoneyMaskedTextController(
      initialValue: value,
      decimalSeparator: decimalSeparator,
    );
  }

  MoneyMaskedTextController percentageController( double value, { String decimalSeparator = "." }) {
    return MoneyMaskedTextController(
      initialValue: value,
      decimalSeparator: decimalSeparator,
      precision: 2,
      rightSymbol: "%"
    );
  }

}
