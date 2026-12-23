import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_operation_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';

/// An operation of the note as reviewed by the user: the ticker and either the existing [asset]
/// that receives it or the [type] of the asset that will be created.
class BrokerageImportItem extends Equatable {
  final BrokerageOperationEntity operation;
  final String ticker;
  final AccountEntity? asset;
  final TypeAccountEntity? type;

  const BrokerageImportItem({ required this.operation, required this.ticker, this.asset, this.type });

  /// Ticker in the stored form (trimmed, upper case).
  String get normalizedTicker => normalize(ticker);

  bool get isNewAsset => asset == null;

  static String normalize( String ticker ) => ticker.trim().toUpperCase();

  BrokerageImportItem copyWith({ String? ticker, AccountEntity? asset, TypeAccountEntity? type, bool clearAsset = false }) {
    return BrokerageImportItem(
      operation: operation,
      ticker: ticker ?? this.ticker,
      asset: clearAsset ? null : ( asset ?? this.asset ),
      type: type ?? this.type,
    );
  }

  @override
  List<Object?> get props => [operation, ticker, asset, type];
}
