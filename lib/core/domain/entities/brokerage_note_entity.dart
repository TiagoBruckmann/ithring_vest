import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_operation_entity.dart';

/// A brokerage note (or trade confirmation) read from the PDF of the broker. Money in minor units
/// (value x 100) in the currency of the note ([coinAcronym], ISO code).
class BrokerageNoteEntity extends Equatable {
  /// Deterministic id (broker + note number, or the trade data when there is no number), so the
  /// same note is never imported twice.
  final String id;
  final String brokerName;

  /// Number of the note; empty when the broker has none (trade confirmations).
  final String number;

  /// Trading day (local date).
  final DateTime tradeDate;
  final String coinAcronym;
  final List<BrokerageOperationEntity> operations;

  /// Income tax withheld on the note ("I.R.R.F."), already deducted from [netAmount].
  final int irrfAmount;

  /// Change of the note in the settlement account: negative when the client pays (debit),
  /// positive when the client receives (credit).
  final int netAmount;

  const BrokerageNoteEntity({
    required this.id,
    required this.brokerName,
    required this.number,
    required this.tradeDate,
    required this.coinAcronym,
    required this.operations,
    required this.netAmount,
    this.irrfAmount = 0,
  });

  /// Fees of the note (settlement, registration, exchange, brokerage, taxes...), derived from the
  /// totals, which every broker shows: sales − purchases − IRRF − net.
  int get feesAmount {
    final operationsAmount = operations.fold(0, (total, operation) => total + operation.signedAmount);
    return operationsAmount - irrfAmount - netAmount;
  }

  /// Operations of a market that is not imported yet (e.g. options): the note cannot be imported,
  /// since its totals include them.
  bool get hasUnsupportedOperations => operations.any((operation) => !operation.market.isSupported);

  /// The totals of the note are consistent: there are operations and the fees are not negative.
  bool get isBalanced => operations.isNotEmpty && feesAmount >= 0;

  @override
  List<Object?> get props => [id, brokerName, number, tradeDate, coinAcronym, operations, irrfAmount, netAmount];
}
