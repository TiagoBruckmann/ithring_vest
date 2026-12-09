import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';

/// Position of an asset: the invested value (cost, minor units in the asset currency) and the
/// quantity held (0 for an asset without quantity, e.g. fixed income).
class InvestmentPosition extends Equatable {
  final int amount;
  final double quantity;

  const InvestmentPosition({ required this.amount, required this.quantity });

  @override
  List<Object?> get props => [amount, quantity];
}

/// Pure rules of the investment releases, shared by the write (data source), the validation (use
/// case) and the preview (form). Quantities are handled as integers scaled by
/// [QuoteConverter.scaleFactor] (8 decimal places), so no `double` arithmetic touches them, and
/// money is rounded half-even like every other conversion.
abstract final class InvestmentCalculator {

  /// Position after the operation, or null when it is not possible: a sale above the quantity
  /// held (or above the invested value, without quantity), an invalid quantity or a result above
  /// the ceiling of the [CoinFormatter].
  ///
  /// - buy: the invested value grows by [value] and the quantity by [quantity];
  /// - sell with quantity: the quantity drops by [quantity] and the invested value by its cost at
  ///   the average price (`amount x sold / held`); selling everything clears the cost exactly;
  /// - sell without quantity: the invested value drops by [value].
  static InvestmentPosition? apply({
    required InvestmentOperationEnum operation,
    required InvestmentPosition position,
    required int value,
    required double quantity,
    required bool hasQuantity,
  }) {
    if ( !hasQuantity ) {
      return _applyAmount(operation, position, value);
    }

    final held = QuoteConverter.scaledFromNum(position.quantity);
    final moved = QuoteConverter.scaledFromNum(quantity);
    if ( held == null || moved == null || moved <= BigInt.zero ) {
      return null;
    }

    if ( operation.isBuy ) {
      final amount = position.amount + value;
      if ( amount > CoinFormatter.maxAmountInCents ) {
        return null;
      }

      return InvestmentPosition(amount: amount, quantity: _toQuantity(held + moved));
    }

    if ( moved > held ) {
      return null;
    }

    final cost = ( moved == held )
        ? position.amount
        : QuoteConverter.divideHalfEven(BigInt.from(position.amount) * moved, held).toInt();

    return InvestmentPosition(amount: position.amount - cost, quantity: _toQuantity(held - moved));
  }

  /// Average price of one unit in minor units (invested value / quantity, half-even), or null
  /// without quantity. Calculated at runtime, never persisted.
  static int? averagePrice( InvestmentPosition position ) {
    final quantity = QuoteConverter.scaledFromNum(position.quantity);
    if ( quantity == null || quantity <= BigInt.zero ) {
      return null;
    }

    final price = QuoteConverter.divideHalfEven(BigInt.from(position.amount) * QuoteConverter.scaleFactor, quantity);
    if ( price > BigInt.from(CoinFormatter.maxAmountInCents) ) {
      return null;
    }

    return price.toInt();
  }

  /// Quantity typed by the user ("0,5" or "0.5"), or null when it is not a positive number with at
  /// most [QuoteConverter.scale] decimal places (never silently truncated).
  static double? parseQuantity( String value ) {
    final text = value.trim().replaceAll(",", ".");
    final parts = text.split(".");
    if ( parts.length > 1 && parts.last.length > QuoteConverter.scale ) {
      return null;
    }

    final scaled = QuoteConverter.parseScaled(text);
    if ( scaled == null || scaled <= BigInt.zero ) {
      return null;
    }

    return _toQuantity(scaled);
  }

  static InvestmentPosition? _applyAmount( InvestmentOperationEnum operation, InvestmentPosition position, int value ) {
    final amount = operation.isBuy ? position.amount + value : position.amount - value;
    if ( amount < 0 || amount > CoinFormatter.maxAmountInCents ) {
      return null;
    }

    return InvestmentPosition(amount: amount, quantity: position.quantity);
  }

  /// Scaled quantity back to the `double` persisted in `qtd_stock` (the nearest double of the
  /// exact decimal, never an accumulated floating point error).
  static double _toQuantity( BigInt scaled ) {
    final whole = scaled ~/ QuoteConverter.scaleFactor;
    final fraction = ( scaled % QuoteConverter.scaleFactor ).toString().padLeft(QuoteConverter.scale, "0");
    return double.parse("$whole.$fraction");
  }

}
