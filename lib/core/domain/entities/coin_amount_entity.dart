import 'package:equatable/equatable.dart';
import 'package:ithring_vest/session.dart';

/// Sum of values (in minor units) that share the same currency.
class CoinAmountEntity extends Equatable {

  final String coinAcronym, coinSymbol, thousandSeparator, decimalSeparator;
  final int decimalPlaces, amount;

  const CoinAmountEntity({
    required this.coinAcronym, required this.coinSymbol, required this.thousandSeparator,
    required this.decimalSeparator, required this.decimalPlaces, required this.amount,
  });

  CoinAmountEntity add( int value ) {
    return CoinAmountEntity(
      coinAcronym: coinAcronym,
      coinSymbol: coinSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      decimalPlaces: decimalPlaces,
      amount: amount + value,
    );
  }

  String get formattedAmount => Session.coinFormatter.intToCoin(amount, leftSymbol: coinSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator, decimalPlaces: decimalPlaces);

  @override
  List<Object?> get props => [coinAcronym, coinSymbol, thousandSeparator, decimalSeparator, decimalPlaces, amount];

}
