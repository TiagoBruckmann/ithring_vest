import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';

/// The single place where quotations are applied to money.
///
/// Quotations come from the AwesomeAPI as decimals; they are kept as integers scaled by
/// [scaleFactor] (8 decimal places, more digits are truncated) and every multiplication uses
/// `BigInt`, so no `double` touches money. Results are rounded half-even (banker's rounding) to
/// the minor unit (value x 100, the same scale of the [CoinFormatter]).
abstract final class QuoteConverter {

  static const int scale = 8;
  static final BigInt scaleFactor = BigInt.from(10).pow(scale);

  static final RegExp _decimalPattern = RegExp(r'^\d+(\.\d+)?$');

  /// Parses a non-negative decimal text (e.g. "5.3890") into an integer scaled by [scaleFactor].
  /// Returns null when the text is not a plain decimal number.
  static BigInt? parseScaled( String value ) {
    final text = value.trim();
    if ( !_decimalPattern.hasMatch(text) ) {
      return null;
    }

    final parts = text.split(".");
    final fraction = ( parts.length > 1 ) ? parts[1] : "";
    final scaledFraction = ( fraction.length > scale )
        ? fraction.substring(0, scale)
        : fraction.padRight(scale, "0");

    return BigInt.parse(parts.first) * scaleFactor + BigInt.parse(scaledFraction);
  }

  /// Same as [parseScaled] for numbers decoded from JSON (e.g. the crypto price).
  static BigInt? scaledFromNum( num value ) {
    if ( !value.isFinite || value.isNegative ) {
      return null;
    }

    return parseScaled(value.toStringAsFixed(scale));
  }

  /// Converts [amountInCents] by [rateScaled] (target units per source unit).
  /// Returns null when the result is above [CoinFormatter.maxAmountInCents].
  static int? convert( int amountInCents, BigInt rateScaled ) {
    final result = divideHalfEven(BigInt.from(amountInCents) * rateScaled, scaleFactor);
    return _toAmount(result);
  }

  /// Inverse of [rateScaled] (1 / rate), kept at the same scale and rounded half-even: the rate
  /// of the opposite pair when only that one is quoted. Null when the rate is not positive or
  /// the inverse rounds to zero (it would convert everything to zero).
  static BigInt? invertRate( BigInt rateScaled ) {
    if ( rateScaled <= BigInt.zero ) {
      return null;
    }

    final inverse = divideHalfEven(scaleFactor * scaleFactor, rateScaled);
    return ( inverse == BigInt.zero ) ? null : inverse;
  }

  /// Market value, in minor units, of [quantity] units priced at [priceScaled] each.
  /// Returns null when the quantity is invalid or the result is above the ceiling.
  static int? marketValue( double quantity, BigInt priceScaled ) {
    final quantityScaled = scaledFromNum(quantity);
    if ( quantityScaled == null ) {
      return null;
    }

    // quantity x price has 2 x scale decimal places; the minor unit keeps 2 of them.
    final divisor = BigInt.from(10).pow(scale * 2 - 2);
    final result = divideHalfEven(quantityScaled * priceScaled, divisor);
    return _toAmount(result);
  }

  /// Integer division rounded half to even (ties go to the even neighbour).
  static BigInt divideHalfEven( BigInt dividend, BigInt divisor ) {
    final isNegative = dividend.isNegative != divisor.isNegative && dividend != BigInt.zero;
    final absDividend = dividend.abs();
    final absDivisor = divisor.abs();

    BigInt quotient = absDividend ~/ absDivisor;
    final twiceRemainder = ( absDividend % absDivisor ) * BigInt.two;

    if ( twiceRemainder > absDivisor || ( twiceRemainder == absDivisor && quotient.isOdd ) ) {
      quotient += BigInt.one;
    }

    return isNegative ? -quotient : quotient;
  }

  static int? _toAmount( BigInt value ) {
    if ( value.abs() > BigInt.from(CoinFormatter.maxAmountInCents) ) {
      return null;
    }

    return value.toInt();
  }

}
