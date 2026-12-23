import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';

/// One trade of a brokerage note. Money in minor units (value x 100) in the currency of the note.
class BrokerageOperationEntity extends Equatable {
  final InvestmentOperationEnum operation;
  final BrokerageMarketEnum market;

  /// Security as written in the note, e.g. "PETROBRAS PN N2" (SINACOR) or the symbol (Avenue).
  final String security;

  /// Ticker read from the note, or empty when the note brings only the name of the security.
  final String ticker;

  /// Shares or units traded (fractional in some international brokers).
  final double quantity;

  /// Unit price, for display only (the [grossAmount] is the value that is recorded).
  final int price;

  /// Value of the trade without fees.
  final int grossAmount;

  /// Marked as day trade in the note ("D").
  final bool isDayTrade;

  const BrokerageOperationEntity({
    required this.operation,
    required this.market,
    required this.security,
    required this.quantity,
    required this.price,
    required this.grossAmount,
    this.ticker = "",
    this.isDayTrade = false,
  });

  /// Change of the trade in the settlement account before fees: a sale credits, a purchase debits.
  int get signedAmount => operation.isBuy ? -grossAmount : grossAmount;

  @override
  List<Object?> get props => [operation, market, security, ticker, quantity, price, grossAmount, isDayTrade];
}
