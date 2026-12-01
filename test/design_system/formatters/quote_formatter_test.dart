import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/formatters/quote_formatter.dart';
import 'package:ithring_vest/session.dart';

import '../../helpers/fixtures/user_fixtures.dart';
import '../../helpers/quote_helpers.dart';

void main() {
  setUp( () {
    Session.user = buildUser();
  } );

  group( 'QuoteFormatter.rateLabel', () {
    test( 'should show one unit of the source currency in the target one', () {
      // Act
      final label = QuoteFormatter.rateLabel(
        buildRate("USD", "BRL", "5.3890"),
        leftSymbol: "R\$",
        thousandSeparator: ".",
        decimalSeparator: ",",
        decimalPlaces: 2,
      );

      // Assert
      // 5.389 rounded half-even to the cent.
      expect(label, "1 USD = R\$ 5,39");
    } );

    test( 'should use the target currency separators and decimal places', () {
      // Act
      final label = QuoteFormatter.rateLabel(
        buildRate("USD", "JPY", "1520.25"),
        leftSymbol: "¥",
        thousandSeparator: ",",
        decimalSeparator: ".",
        decimalPlaces: 0,
      );

      // Assert
      expect(label, "1 USD = ¥ 1,520");
    } );

    // TODO(owner): revisit when the display of a rate above the ceiling is defined: today the label
    // falls back to zero ("R$ 0,00"), which reads as a zero quotation.
    test( 'should show zero when the rate does not fit the ceiling (provisional)', () {
      // Act
      final label = QuoteFormatter.rateLabel(
        buildRate("BTC", "BRL", "9999999999999999"),
        leftSymbol: "R\$",
        thousandSeparator: ".",
        decimalSeparator: ",",
        decimalPlaces: 2,
      );

      // Assert
      expect(label, "1 BTC = R\$ 0,00");
    } );
  } );

  group( 'QuoteFormatter.cryptoPriceLabel', () {
    test( 'should show one unit of the crypto in its quoted currency', () {
      // Act
      final label = QuoteFormatter.cryptoPriceLabel(
        buildCryptoPrice("BTC", "BRL", "512345.678"),
        leftSymbol: "R\$",
        thousandSeparator: ".",
        decimalSeparator: ",",
        decimalPlaces: 2,
      );

      // Assert
      // 512345.678 rounded half-even to the cent.
      expect(label, "1 BTC = R\$ 512.345,68");
    } );

    test( 'should use the separators of the quoted currency', () {
      // Act
      final label = QuoteFormatter.cryptoPriceLabel(
        buildCryptoPrice("ETH", "USD", "3456.785"),
        leftSymbol: "\$",
        thousandSeparator: ",",
        decimalSeparator: ".",
        decimalPlaces: 2,
      );

      // Assert
      // 3456.785 is a tie: half-even keeps the even cent.
      expect(label, "1 ETH = \$ 3,456.78");
    } );
  } );

  group( 'QuoteFormatter.quantity', () {
    test( 'should show the smallest BTC fraction without scientific notation', () {
      // Act / Assert
      expect(QuoteFormatter.quantity(0.00000001), "0.00000001");
      expect(QuoteFormatter.quantity(0.00012345), "0.00012345");
    } );

    test( 'should drop the trailing zeros', () {
      // Act / Assert
      expect(QuoteFormatter.quantity(2.5), "2.5");
      expect(QuoteFormatter.quantity(0.5), "0.5");
    } );

    test( 'should drop the decimal separator of whole quantities', () {
      // Act / Assert
      expect(QuoteFormatter.quantity(3), "3");
      expect(QuoteFormatter.quantity(10), "10");
      expect(QuoteFormatter.quantity(0), "0");
    } );

    test( 'should keep at most 8 decimal places', () {
      // Act / Assert
      expect(QuoteFormatter.quantity(1.123456789), "1.12345679");
    } );
  } );
}
