import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/model/card_model.dart';
import 'package:ithring_vest/core/data/model/category_model.dart';
import 'package:ithring_vest/core/data/model/type_account_model.dart';

void main() {
  group( 'CardModel.fromJson', () {
    test( 'should format values with the card currency symbol and separators', () {
      final model = CardModel.fromJson({
        "id": "card",
        "account_id": "acc",
        "name": "Card",
        "value_limit": 100050,
        "value_spent": 50025,
        "installment_amount": 0,
        "percentage": 5000,
        "is_active": true,
        "coin_acronym": "USD",
        "coin_symbol": "\$",
        "thousand_separator": ",",
        "decimal_separator": ".",
        "decimal_places": 2,
        "closed_date": 3,
        "due_date": 10,
      });

      expect(model.valueLimit, "\$ 1,000.50");
      expect(model.valueLimitInCents, 100050);
      expect(model.usedPercentage, 5000);
    } );

    test( 'should fail on a document without the required fields', () {
      expect(() => CardModel.fromJson({"id": "card", "value_limit": 1000}), throwsA(isA<TypeError>()));
    } );
  } );

  group( 'CategoryModel.fromJson', () {
    test( 'should read default categories with empty currency and without icon color', () {
      final model = CategoryModel.fromJson({
        "id": "house",
        "name": "default_categories.house",
        "is_revenue": false,
        "is_essential_expense": true,
        "icon": 0xe318,
        "icon_font_family": "MaterialIcons",
        "value_limit": 0,
        "value_spent": 0,
        "percentage": 0,
        "decimal_places": 2,
        "coin_acronym": "",
        "coin_symbol": "",
        "thousand_separator": "",
        "decimal_separator": "",
      });

      expect(model.hasOwnCoin, isFalse);
      expect(model.icon?.codePoint, 0xe318);
      expect(model.icon?.color, isNull);
      expect(model.valueLimit, 0);
    } );
  } );

  group( 'TypeAccountModel.fromJson', () {
    test( 'should keep decimal places as quantity precision and accept int rates', () {
      final model = TypeAccountModel.fromJson({
        "id": "btc",
        "name": "default_type_account.crypto",
        "decimal_places": 8,
        "rate": 1,
        "is_investment_account": true,
      });

      expect(model.decimalPlaces, 8);
      expect(model.rate, 1.0);
      expect(model.icon, isNull);
      expect(model.cryptoTicker, isNull);
    } );

    test( 'should read the crypto ticker when the type has one', () {
      // Act
      final model = TypeAccountModel.fromJson({
        "id": "btc",
        "name": "default_type_account.bitcoin",
        "decimal_places": 18,
        "crypto_ticker": "ETH",
      });

      // Assert
      expect(model.cryptoTicker, "ETH");
      expect(model.quantityPlaces, 8);
    } );
  } );
}
