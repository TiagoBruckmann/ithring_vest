import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/account_model.dart';
import 'package:ithring_vest/core/data/model/brokerage_import_batch_model.dart';
import 'package:ithring_vest/core/data/model/release_model.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_batch.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/brokerage_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';

void main() {
  final note = buildBrokerageNote(irrf: 15, operations: [buildBrokerageOperation(isDayTrade: true)]);
  final release = ReleaseEntity(
    id: "release",
    type: ReleaseTypeEnum.investment,
    description: "PETR4 · Rico 1",
    amount: 300100,
    date: DateTime(2026, 11, 10, 12),
    coin: brl,
    accountId: "broker",
    assetAccountId: "petr4",
    assetAmount: 300100,
    assetCoin: brl,
    quantity: 100,
    brokerageNoteId: note.id,
    isDayTrade: true,
  );
  final batch = BrokerageImportBatch(
    note: note,
    settlementAccount: buildAccount(id: "broker"),
    newAssets: [buildAsset(id: "petr4")],
    releases: [release],
    items: [buildImportItem(operation: note.operations.single)],
    fees: const [100],
  );

  group( 'BrokerageImportBatchModel', () {
    test( 'should keep the batch and expose the models of the documents', () {
      // Act
      final model = BrokerageImportBatchModel.fromEntity(batch);

      // Assert
      expect(model.props, batch.props);
      expect(model.assetModels.single, isA<AccountModel>().having((asset) => asset.id, "id", "petr4"));
      expect(model.releaseModels.single, isA<ReleaseModel>().having((release) => release.id, "id", "release"));
    } );

    test( 'should write the note with its totals and the split of each operation', () {
      // Act
      final json = BrokerageImportBatchModel.fromEntity(batch).noteJson();

      // Assert
      expect(json["id"], note.id);
      expect(json["broker_name"], "Rico");
      expect(json["number"], "1");
      expect(json["trade_date"], DateTime(2026, 11, 10, 12).toUtc().toIso8601String());
      expect(json["coin_acronym"], "BRL");
      expect(json["coin_symbol"], "R\$");
      expect(json["decimal_places"], 2);
      expect(json["settlement_account_id"], "broker");
      expect(json["fees_amount"], 100);
      expect(json["irrf_amount"], 15);
      expect(json["net_amount"], note.netAmount);
      expect(json["created_at"], isNotNull);
      expect(json["operations"], [
        {
          "release_id": "release",
          "asset_account_id": "petr4",
          "ticker": "PETR4",
          "security": "PETROBRAS PN N2",
          "operation": InvestmentOperationEnum.buy.name,
          "market": "spot",
          "quantity": 100.0,
          "price": 3000,
          "gross_amount": 300000,
          "fee_amount": 100,
          "is_day_trade": true,
        },
      ]);
    } );
  } );
}
