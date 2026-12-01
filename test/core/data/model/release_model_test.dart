import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/release_model.dart';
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
}
