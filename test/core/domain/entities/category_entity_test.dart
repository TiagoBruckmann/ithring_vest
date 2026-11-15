import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/session.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/domain_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';

void main() {
  setUp( () {
    Session.user = buildUser();
  } );

  group( 'CategoryEntity.empty', () {
    test( 'should be a BRL essential-free category without values', () {
      // Act
      const create = CategoryEntity.empty;
      final category = create();

      // Assert
      expect(category.id, isEmpty);
      expect(category.coinAcronym, "BRL");
      expect(category.hasOwnCoin, isTrue);
      expect(category.valueLimit, 0);
      expect(category.valueSpent, 0);
      expect(category.decimalPlaces, 2);
      expect(category.isSelected, isFalse);
      expect(category.isDefaultCoin, isTrue);
    } );
  } );

  group( 'CategoryEntity.copyWith', () {
    test( 'should keep every field when nothing is informed', () {
      // Arrange
      final category = buildCategory(coin: usd);

      // Act
      final copy = category.copyWith();

      // Assert
      expect(copy, category);
    } );

    test( 'should replace the limit, selection and every currency field', () {
      // Arrange
      final category = buildCategory(coin: null);

      // Act
      final copy = category.copyWith(valueLimit: 123, isSelected: true, isDefaultCoin: false, coin: jpy);

      // Assert
      expect(copy.valueLimit, 123);
      expect(copy.isSelected, isTrue);
      expect(copy.isDefaultCoin, isFalse);
      expect(copy.coinAcronym, "JPY");
      expect(copy.coinSymbol, "¥");
      expect(copy.thousandSeparator, ",");
      expect(copy.decimalSeparator, ".");
      expect(copy.decimalPlaces, 0);
      expect(copy.valueSpent, category.valueSpent);
      expect(copy.icon, testIcon);
    } );
  } );

  group( 'CategoryEntity.hasOwnCoin', () {
    test( 'should be false for default categories without currency', () {
      // Act / Assert
      expect(buildCategory(coin: null).hasOwnCoin, isFalse);
      expect(const CategoryEntity("id", "name", null, false, true, 0, 0, 0, 2, coinAcronym: "  ").hasOwnCoin, isFalse);
    } );
  } );

  group( 'CategoryEntity.usedPercentage', () {
    test( 'should calculate the used share of the limit multiplied by 100', () {
      expect(buildCategory(valueLimit: 120000, valueSpent: 42080).usedPercentage, 3506);
    } );

    test( 'should go above 100% when the spent value passes the limit', () {
      expect(buildCategory(valueLimit: 10000, valueSpent: 15000).usedPercentage, 15000);
    } );

    test( 'should be zero without a limit, ignoring the legacy stored percentage', () {
      expect(buildCategory(valueLimit: 0, valueSpent: 5000).usedPercentage, 0);
    } );

    test( 'should not overflow with the maximum amount', () {
      expect(buildCategory(valueLimit: 99999999999999, valueSpent: 99999999999999).usedPercentage, 10000);
    } );
  } );

  group( 'CategoryEntity JSON', () {
    test( 'should persist its own currency and values in minor units', () {
      // Arrange
      final category = buildCategory(coin: usd, valueSpent: 1999);

      // Act
      final json = category.toJson();

      // Assert
      expect(json["id"], "category");
      expect(json["name"], "name_category");
      expect(json["coin_acronym"], "USD");
      expect(json["coin_symbol"], "\$");
      expect(json["thousand_separator"], ",");
      expect(json["decimal_separator"], ".");
      expect(json["decimal_places"], 2);
      expect(json["icon"], testIcon.codePoint);
      expect(json["icon_font_family"], testIcon.fontFamily);
      expect(json["icon_color"], testIcon.color);
      expect(json["value_limit"], 50000);
      expect(json["value_spent"], 1999);
      // 19,99 of 500,00 = 3,99%.
      expect(json["percentage"], 399);
      expect(json["is_essential_expense"], isTrue);
      expect(json["is_revenue"], isFalse);
      expect(DateTime.parse(json["created_at"] as String).isUtc, isTrue);
    } );

    test( 'should persist default categories with the user currency', () {
      // Arrange
      Session.user = buildUser();
      const category = CategoryEntity("salary", "salary", null, true, false, 0, 0, 0, 2);

      // Act
      final json = category.toJson();

      // Assert
      expect(json["coin_acronym"], "BRL");
      expect(json["coin_symbol"], "R\$");
      expect(json["thousand_separator"], ".");
      expect(json["decimal_separator"], ",");
      expect(json["decimal_places"], 2);
      expect(json["icon"], isNull);
      expect(json["is_revenue"], isTrue);
    } );

    test( 'should send the currency and values on update', () {
      // Arrange
      final category = buildCategory(coin: null, valueLimit: 700, valueSpent: 300);

      // Act
      final json = category.updateJson();

      // Assert
      expect(json["id"], "category");
      expect(json["coin_acronym"], "BRL");
      expect(json["value_limit"], 700);
      expect(json["value_spent"], 300);
      // 3,00 of 7,00 = 42,85% (truncated).
      expect(json["percentage"], 4285);
      expect(json.containsKey("name"), isFalse);
      expect(DateTime.parse(json["updated_at"] as String).isUtc, isTrue);
    } );

    test( 'should recalculate the percentage when the limit changes, ignoring the stored one', () {
      // Arrange: stored as 50% of a 1.000,00 limit.
      const stored = CategoryEntity("food", "food", null, false, true, 100000, 50000, 5000, 2);

      // Act
      final json = stored.copyWith(valueLimit: 200000).updateJson();

      // Assert
      expect(json["percentage"], 2500);
    } );
  } );

  group( 'CategoryEntity equality', () {
    test( 'should compare by value', () {
      // Act / Assert
      expect(buildCategory(), buildCategory());
      expect(buildCategory() == buildCategory(isRevenue: true), isFalse);
      expect(buildCategory().toString(), "CategoryEntity(category, name_category, isRevenue: false, isEssentialExpense: true)");
    } );
  } );
  group( 'CategoryEntity.create', () {
    test( 'should start without id and expenses, with the currency of the informed coin', () {
      // Act
      final category = CategoryEntity.create(
        name: "Mercado",
        icon: testIcon,
        isRevenue: false,
        isEssentialExpense: true,
        valueLimit: 30000,
        coin: usd,
      );

      // Assert
      expect(category.id, isEmpty);
      expect(category.name, "Mercado");
      expect(category.icon, testIcon);
      expect(category.isEssentialExpense, isTrue);
      expect(category.isRevenue, isFalse);
      expect(category.valueLimit, 30000);
      expect(category.valueSpent, 0);
      expect(category.percentage, 0);
      expect(category.coinAcronym, "USD");
      expect(category.coinSymbol, usd.symbol);
      expect(category.thousandSeparator, usd.thousandSeparator);
      expect(category.decimalSeparator, usd.decimalSeparator);
      expect(category.decimalPlaces, usd.decimalPlaces);
      expect(category.toJson()["coin_acronym"], "USD");
    } );
  } );
}
