import 'package:ithring_vest/core/domain/entities/crypto_price_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';
import 'package:ithring_vest/session.dart';

/// Display of quotations. The rate itself is never money; it is shown as the value of one unit
/// of the source currency in the target one (e.g. "1 USD = R$ 5,39").
abstract final class QuoteFormatter {

  static String rateLabel(
    ExchangeRateEntity rate, {
    required String leftSymbol,
    required String thousandSeparator,
    required String decimalSeparator,
    required int decimalPlaces,
  }) {
    return _unitLabel(
      rate.fromAcronym,
      rate.rateScaled,
      leftSymbol: leftSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      decimalPlaces: decimalPlaces,
    );
  }

  /// Price of one unit of the crypto in its quoted currency (e.g. "1 BTC = R$ 500.000,00").
  static String cryptoPriceLabel(
    CryptoPriceEntity price, {
    required String leftSymbol,
    required String thousandSeparator,
    required String decimalSeparator,
    required int decimalPlaces,
  }) {
    return _unitLabel(
      price.ticker,
      price.priceScaled,
      leftSymbol: leftSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      decimalPlaces: decimalPlaces,
    );
  }

  static String _unitLabel(
    String fromAcronym,
    BigInt valueScaled, {
    required String leftSymbol,
    required String thousandSeparator,
    required String decimalSeparator,
    required int decimalPlaces,
  }) {
    final oneUnit = QuoteConverter.convert(100, valueScaled) ?? 0;
    final value = Session.coinFormatter.intToCoin(
      oneUnit,
      leftSymbol: leftSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      decimalPlaces: decimalPlaces,
    );

    return "1 $fromAcronym = $value";
  }

  /// Quantity of an asset without trailing zeros (e.g. 0.00012345, never "1.2345e-4").
  static String quantity( double value ) {
    final text = value.toStringAsFixed(QuoteConverter.scale);
    return text.replaceFirst(RegExp(r'\.?0+$'), "");
  }

}
