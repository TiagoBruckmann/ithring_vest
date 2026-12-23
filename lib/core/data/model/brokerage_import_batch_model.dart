import 'package:ithring_vest/core/data/model/account_model.dart';
import 'package:ithring_vest/core/data/model/release_model.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_batch.dart';

/// Brokerage note document (`brokerage_notes/{uid}/{uid}/{id}`) and the documents it creates.
/// The note keeps the totals (fees, IRRF, net) and the split of each operation (gross value and
/// fee), used by the income tax report; the releases keep the effects on the balances.
class BrokerageImportBatchModel extends BrokerageImportBatch {
  const BrokerageImportBatchModel({
    required super.note,
    required super.settlementAccount,
    required super.newAssets,
    required super.releases,
    required super.items,
    required super.fees,
  });

  factory BrokerageImportBatchModel.fromEntity( BrokerageImportBatch batch ) {
    return BrokerageImportBatchModel(
      note: batch.note,
      settlementAccount: batch.settlementAccount,
      newAssets: batch.newAssets,
      releases: batch.releases,
      items: batch.items,
      fees: batch.fees,
    );
  }

  List<AccountModel> get assetModels => newAssets.map(AccountModel.fromEntity).toList();

  List<ReleaseModel> get releaseModels => releases.map(ReleaseModel.fromEntity).toList();

  Map<String, dynamic> noteJson() {
    final account = settlementAccount;
    return {
      "id": note.id,
      "broker_name": note.brokerName,
      "number": note.number,
      // Trading day at noon (local), so the UTC date never moves to another day.
      "trade_date": DateTime(note.tradeDate.year, note.tradeDate.month, note.tradeDate.day, 12).toUtc().toIso8601String(),
      "coin_acronym": account.coinAcronym,
      "coin_symbol": account.coinSymbol,
      "thousand_separator": account.thousandSeparator,
      "decimal_separator": account.decimalSeparator,
      "decimal_places": account.decimalPlaces,
      "settlement_account_id": account.id,
      "fees_amount": note.feesAmount,
      "irrf_amount": note.irrfAmount,
      "net_amount": note.netAmount,
      "operations": [
        for ( var i = 0; i < releases.length; i++ ) {
          "release_id": releases[i].id,
          "asset_account_id": releases[i].assetAccountId,
          "ticker": items[i].normalizedTicker,
          "security": items[i].operation.security,
          "operation": items[i].operation.operation.name,
          "market": items[i].operation.market.name,
          "quantity": items[i].operation.quantity,
          "price": items[i].operation.price,
          "gross_amount": items[i].operation.grossAmount,
          "fee_amount": fees[i],
          "is_day_trade": items[i].operation.isDayTrade,
        },
      ],
      "created_at": DateTime.now().toUtc().toIso8601String(),
    };
  }
}
