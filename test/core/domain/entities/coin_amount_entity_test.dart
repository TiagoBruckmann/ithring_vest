import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/coin_amount_entity.dart';

void main() {
  const usdAmount = CoinAmountEntity(
    coinAcronym: "USD",
    coinSymbol: "\$",
    thousandSeparator: ",",
    decimalSeparator: ".",
    decimalPlaces: 2,
    amount: 1000,
  );

  group( 'CoinAmountEntity.add', () {
    test( 'should sum the value and keep the currency', () {
      // Act
      final result = usdAmount.add(-250);

      // Assert
      expect(result.amount, 750);
      expect(result.coinAcronym, "USD");
      expect(result.coinSymbol, "\$");
      expect(result.thousandSeparator, ",");
      expect(result.decimalSeparator, ".");
      expect(result.decimalPlaces, 2);
    } );
  } );

  group( 'CoinAmountEntity.formattedAmount', () {
    test( 'should format with its own currency', () {
      // Act / Assert
      expect(usdAmount.add(99999998999).formattedAmount, "\$ 999,999,999.99");
    } );

    test( 'should format without decimal separator when the currency has no decimal places', () {
      // Arrange
      const jpyAmount = CoinAmountEntity(
        coinAcronym: "JPY",
        coinSymbol: "¥",
        thousandSeparator: ",",
        decimalSeparator: ".",
        decimalPlaces: 0,
        amount: 100000,
      );

      // Act / Assert
      expect(jpyAmount.formattedAmount, "¥ 1,000");
    } );
  } );

  group( 'CoinAmountEntity equality', () {
    test( 'should compare by value', () {
      // Act / Assert
      expect(usdAmount.add(0), usdAmount);
      expect(usdAmount.add(1) == usdAmount, isFalse);
    } );
  } );
}
