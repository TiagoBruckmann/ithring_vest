import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/coin_model.dart';

import '../../../helpers/fixtures/data_fixtures.dart';

void main() {
  group( 'CoinModel.fromJson', () {
    test( 'should read the ISO code, symbol, separators and decimal places', () {
      // Act
      final model = CoinModel.fromJson({
        "acronym": "USD",
        "name": "coins.USD",
        "symbol": "\$",
        "thousand_separator": ",",
        "decimal_separator": ".",
        "decimal_places": 2,
      });

      // Assert
      expect(model.acronym, "USD");
      expect(model.name, "coins.USD");
      expect(model.symbol, "\$");
      expect(model.thousandSeparator, ",");
      expect(model.decimalSeparator, ".");
      expect(model.decimalPlaces, 2);
    } );

    test( 'should keep zero decimal places for currencies without cents', () {
      expect(CoinModel.fromJson(coinJson("JPY", decimalPlaces: 0)).decimalPlaces, 0);
    } );

    test( 'should fail on a document without the required fields', () {
      expect(() => CoinModel.fromJson({"acronym": "BRL"}), throwsA(isA<TypeError>()));
    } );
  } );
}
