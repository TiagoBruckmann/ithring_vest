import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/coin_enum.dart';

void main() {
  group( 'CoinEnum', () {
    test( 'should keep ISO code, symbol and separators of each currency', () {
      // Act / Assert
      expect(CoinEnum.dollar.acronym, "USD");
      expect(CoinEnum.dollar.coinSymbol, "\$");
      expect(CoinEnum.dollar.thousandSeparator, ",");
      expect(CoinEnum.dollar.decimalSeparator, ".");
      expect(CoinEnum.euro.acronym, "EUR");
      expect(CoinEnum.euro.coinSymbol, "€");
      expect(CoinEnum.euro.thousandSeparator, ".");
      expect(CoinEnum.euro.decimalSeparator, ",");
      expect(CoinEnum.pound.acronym, "GBP");
      expect(CoinEnum.pound.coinSymbol, "£");
      expect(CoinEnum.values, hasLength(3));
    } );
  } );
}
