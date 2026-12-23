import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/release_model.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';

void main() {
  group( 'ReleaseModel JSON', () {
    test( 'should persist the release with the date in UTC and the origin currency', () {
      // Act
      final json = ReleaseModel.fromEntity(buildRelease()).toJson();

      // Assert
      expect(json["id"], "release");
      expect(json["type"], "expense");
      expect(json["description"], "Almoço");
      expect(json["amount"], 3500);
      expect(json["date"], releaseNow.toUtc().toIso8601String());
      expect(DateTime.parse(json["date"] as String).isUtc, isTrue);
      expect(json["account_id"], "checking");
      expect(json["card_id"], "");
      expect(json["category_id"], "house");
      expect(json["payment_method_id"], "pix");
      expect(json["coin_acronym"], "BRL");
      expect(json["coin_symbol"], "R\$");
      expect(json["thousand_separator"], ".");
      expect(json["decimal_separator"], ",");
      expect(json["decimal_places"], 2);
      expect(json["destination_coin_acronym"], "");
      expect(json["destination_decimal_places"], 0);
      expect(DateTime.parse(json["created_at"] as String).isUtc, isTrue);
    } );

    test( 'should read back a transfer between currencies', () {
      // Arrange
      final release = buildRelease(type: ReleaseTypeEnum.transfer, categoryId: "", paymentMethodId: "", destinationAccountId: "avenue", destinationAmount: 19826, destinationCoin: usd);

      // Act
      final model = ReleaseModel.fromJson(ReleaseModel.fromEntity(release).toJson());

      // Assert
      expect(model.type, ReleaseTypeEnum.transfer);
      expect(model.date, releaseNow.toUtc());
      expect(model.coin.acronym, "BRL");
      expect(model.coin.name, "coins.BRL");
      expect(model.destinationAccountId, "avenue");
      expect(model.destinationAmount, 19826);
      expect(model.destinationCoin?.acronym, "USD");
      expect(model.destinationCoin?.decimalSeparator, ".");
    } );

    test( 'should persist and read back the amount and the currency of the category', () {
      // Arrange
      final release = buildRelease(amount: 1000, coin: usd, categoryAmount: 5250, categoryCoin: brl);

      // Act
      final json = ReleaseModel.fromEntity(release).toJson();
      final model = ReleaseModel.fromJson(json);

      // Assert
      expect(json["category_amount"], 5250);
      expect(json["category_coin_acronym"], "BRL");
      expect(json["category_coin_symbol"], "R\$");
      expect(json["category_decimal_places"], 2);
      expect(model.categoryAmount, 5250);
      expect(model.categoryCoin?.acronym, "BRL");
      expect(model.categoryCoin?.decimalSeparator, ",");
    } );

    test( 'should persist a transfer without category amount and currency', () {
      // Arrange
      final release = buildRelease(type: ReleaseTypeEnum.transfer, categoryId: "", destinationAccountId: "avenue", destinationAmount: 100, destinationCoin: usd);

      // Act
      final json = ReleaseModel.fromEntity(release).toJson();

      // Assert
      expect(json["category_amount"], 0);
      expect(json["category_coin_acronym"], "");
      expect(ReleaseModel.fromJson(json).categoryCoin, isNull);
    } );

    test( 'should read a release without destination currency', () {
      // Act
      final model = ReleaseModel.fromJson(ReleaseModel.fromEntity(buildRelease()).toJson());

      // Assert
      expect(model.destinationCoin, isNull);
      expect(model.categoryId, "house");
    } );

    test( 'should read a document without the destination currency fields', () {
      // Arrange
      final json = ReleaseModel.fromEntity(buildRelease()).toJson()..remove("destination_coin_acronym");

      // Act / Assert
      expect(ReleaseModel.fromJson(json).destinationCoin, isNull);
    } );

    test( 'should generate an id only for a new release', () {
      // Act
      final generated = ReleaseModel.fromEntity(buildRelease(id: " "));
      final kept = ReleaseModel.fromEntity(buildRelease(id: "kept"));

      // Assert
      expect(generated.id, hasLength(20));
      expect(kept.id, "kept");
    } );
  } );

  group( 'ReleaseModel investment', () {
    test( 'should persist and read back the operation, the asset and the quantity', () {
      // Arrange
      final release = buildInvestment(operation: InvestmentOperationEnum.sell, amount: 52500, assetAmount: 10000, assetCoin: usd, quantity: 0.00012345);

      // Act
      final json = ReleaseModel.fromEntity(release).toJson();
      final model = ReleaseModel.fromJson(json);

      // Assert
      expect(json["type"], "investment");
      expect(json["operation"], "sell");
      expect(json["asset_account_id"], "stock");
      expect(json["asset_amount"], 10000);
      expect(json["asset_coin_acronym"], "USD");
      expect(json["asset_decimal_separator"], ".");
      expect(json["quantity"], 0.00012345);
      expect(json["category_amount"], 0);
      expect(model.operation, InvestmentOperationEnum.sell);
      expect(model.assetAccountId, "stock");
      expect(model.assetAmount, 10000);
      expect(model.quantity, 0.00012345);
      expect(model.date, releaseNow.toUtc());
      expect(model.assetCoin?.name, "coins.USD");
    } );

    test( 'should read a quantity stored as an integer', () {
      // Arrange
      final json = ReleaseModel.fromEntity(buildInvestment()).toJson()..["quantity"] = 5;

      // Act / Assert
      expect(ReleaseModel.fromJson(json).quantity, 5.0);
    } );

    test( 'should require the investment fields only in an investment', () {
      // Arrange
      final withoutAsset = ReleaseModel.fromEntity(buildInvestment()).toJson()..remove("asset_account_id");
      final withoutOperation = ReleaseModel.fromEntity(buildInvestment()).toJson()..remove("operation");

      // Act / Assert
      expect(() => ReleaseModel.fromJson(withoutAsset), throwsA(isA<TypeError>()));
      expect(() => ReleaseModel.fromJson(withoutOperation), throwsA(isA<TypeError>()));
    } );

    test( 'should not persist nor require the investment fields in the other releases', () {
      // Arrange
      final json = ReleaseModel.fromEntity(buildRelease()).toJson();

      // Act
      final model = ReleaseModel.fromJson(json);

      // Assert
      expect(json.containsKey("operation"), isFalse);
      expect(json.containsKey("asset_account_id"), isFalse);
      expect(json.containsKey("quantity"), isFalse);
      expect(model.operation, InvestmentOperationEnum.buy);
      expect(model.assetAccountId, "");
      expect(model.assetCoin, isNull);
      expect(model.quantity, 0);
    } );
  } );

  group( 'ReleaseModel brokerage note', () {
    test( 'should persist and read back the note and the day trade of an imported investment', () {
      // Arrange
      final release = buildInvestment(brokerageNoteId: "13434335000160_1", isDayTrade: true, date: releaseNow.toUtc());

      // Act
      final json = ReleaseModel.fromEntity(release).toJson();
      final model = ReleaseModel.fromJson(json);

      // Assert
      expect(json["brokerage_note_id"], "13434335000160_1");
      expect(json["is_day_trade"], isTrue);
      expect(model.brokerageNoteId, "13434335000160_1");
      expect(model.isDayTrade, isTrue);
      expect(model.props, release.props);
    } );

    test( 'should not persist nor require the note fields in a release registered by hand', () {
      // Act
      final json = ReleaseModel.fromEntity(buildInvestment()).toJson();
      final model = ReleaseModel.fromJson(json);

      // Assert
      expect(json.containsKey("brokerage_note_id"), isFalse);
      expect(json.containsKey("is_day_trade"), isFalse);
      expect(model.brokerageNoteId, isEmpty);
      expect(model.isDayTrade, isFalse);
    } );
  } );
}
