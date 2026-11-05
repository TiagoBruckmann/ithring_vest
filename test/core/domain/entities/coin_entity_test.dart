import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';

void main() {
  group( 'CoinEntity', () {
    test( 'should create an empty currency with 2 decimal places', () {
      // Act
      const create = CoinEntity.empty;
      final coin = create();

      // Assert
      expect(coin.name, isEmpty);
      expect(coin.acronym, isEmpty);
      expect(coin.symbol, isEmpty);
      expect(coin.thousandSeparator, isEmpty);
      expect(coin.decimalSeparator, isEmpty);
      expect(coin.decimalPlaces, 2);
    } );

    test( 'should create the default BRL currency', () {
      // Act
      const create = CoinEntity.defaultBrl;
      final coin = create();

      // Assert
      expect(coin.name, "coins.BRL");
      expect(coin.acronym, "BRL");
      expect(coin.symbol, "R\$");
      expect(coin.thousandSeparator, ".");
      expect(coin.decimalSeparator, ",");
      expect(coin.decimalPlaces, 2);
    } );

    test( 'should compare by value and differ by ISO code even with the same symbol', () {
      // Arrange
      const cad = CoinEntity(name: "coins.CAD", acronym: "CAD", symbol: "\$", thousandSeparator: ",", decimalSeparator: ".", decimalPlaces: 2);

      // Act / Assert
      expect(const CoinEntity.defaultBrl(), brl);
      expect(cad == usd, isFalse);
      expect(usd.toString(), "CoinEntity(coins.USD, USD, \$)");
    } );
  } );
}
