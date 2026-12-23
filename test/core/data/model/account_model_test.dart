import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/account_model.dart';

void main() {
  Map<String, dynamic> usdJson() => {
    "id": "acc",
    "name": "Wise",
    "father": "",
    "type_account": "default_type_account.international",
    "is_default": false,
    "is_blocked": false,
    "is_investment_account": false,
    "amount": 100050,
    "old_balance": 0,
    "qtd_stock": 0,
    "has_rate": false,
    "has_qtd_stock": false,
    "icon": 0xe0b2,
    "icon_font_family": "MaterialIcons",
    "icon_color": 0xFF00FF00,
    "coin_acronym": "USD",
    "coin_symbol": "\$",
    "thousand_separator": ",",
    "decimal_separator": ".",
    "decimal_places": 2,
  };

  group( 'AccountModel.fromJson', () {
    test( 'should keep every currency field of the document', () {
      final model = AccountModel.fromJson(usdJson());

      expect(model.coinAcronym, "USD");
      expect(model.coinSymbol, "\$");
      expect(model.thousandSeparator, ",");
      expect(model.decimalSeparator, ".");
      expect(model.amount, "\$ 1,000.50");
      expect(model.amountInCents, 100050);
    } );

    test( 'should round trip the amount through toJson', () {
      final json = AccountModel.fromJson(usdJson()).toJson();

      expect(json["amount"], 100050);
      expect(json["coin_acronym"], "USD");
      expect(json["icon"], 0xe0b2);
    } );

    test( 'should fail on a document without the required currency fields', () {
      final json = usdJson()..remove("coin_acronym");

      expect(() => AccountModel.fromJson(json), throwsA(isA<TypeError>()));
    } );

    test( 'should read whole quantities stored as int and icons without color', () {
      final json = usdJson()
        ..remove("icon_color")
        ..["qtd_stock"] = 3;

      final model = AccountModel.fromJson(json);

      expect(model.qtdStock, 3.0);
      expect(model.icon?.color, isNull);
    } );
  } );

  group( 'AccountEntity.copyWith', () {
    test( 'should keep children and aggregators and format with the account currency', () {
      final model = AccountModel.fromJson(usdJson());
      final father = model.copyWith(totalAmount: 5, accountsChildren: [model]);

      final updated = father.copyWith(amount: 200000);

      expect(updated.amount, "\$ 2,000.00");
      expect(updated.accountsChildren, hasLength(1));
      expect(updated.totalAmount, 5);
      expect(updated.coinAcronym, "USD");
    } );
  } );

  group( 'AccountModel crypto ticker', () {
    test( 'should read the optional crypto ticker', () {
      // Arrange
      final json = usdJson()..["crypto_ticker"] = "BTC";

      // Act
      final model = AccountModel.fromJson(json);

      // Assert
      expect(model.cryptoTicker, "BTC");
      expect(model.isCrypto, isTrue);
      expect(model.toJson()["crypto_ticker"], "BTC");
    } );

    test( 'should not have a ticker when the document has none', () {
      // Act
      final model = AccountModel.fromJson(usdJson());

      // Assert
      expect(model.cryptoTicker, isNull);
      expect(model.isCrypto, isFalse);
    } );

    test( 'should keep the ticker when built from the entity', () {
      // Arrange
      final entity = AccountModel.fromJson(usdJson()..["crypto_ticker"] = "ETH");

      // Act
      final model = AccountModel.fromEntity(entity);

      // Assert
      expect(model.cryptoTicker, "ETH");
    } );
  } );

  group( 'AccountModel asset ticker', () {
    test( 'should read, write and keep the optional ticker of an imported asset', () {
      // Arrange
      final json = usdJson()..["ticker"] = "AAPL";

      // Act
      final model = AccountModel.fromJson(json);

      // Assert
      expect(model.ticker, "AAPL");
      expect(model.toJson()["ticker"], "AAPL");
      expect(AccountModel.fromEntity(model).ticker, "AAPL");
    } );

    test( 'should not write a ticker when the account has none', () {
      // Act
      final model = AccountModel.fromJson(usdJson());

      // Assert
      expect(model.ticker, isNull);
      expect(model.toJson().containsKey("ticker"), isFalse);
    } );
  } );
}
