import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/session.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/domain_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';

void main() {
  setUp( () {
    Session.user = buildUser();
  } );

  group( 'CardEntity.empty', () {
    test( 'should use the default closing and due days', () {
      // Act
      const create = CardEntity.empty;
      final card = create();

      // Assert
      expect(card.id, isEmpty);
      expect(card.closedDate, 3);
      expect(card.dueDate, 10);
      expect(card.isActive, isTrue);
      expect(card.decimalPlaces, 2);
    } );
  } );

  group( 'CardEntity.create', () {
    test( 'should copy the linked account currency and start without spending', () {
      // Act
      final card = CardEntity.create("Card", "account", "\$ 5,000.00", 5, 15, usd);

      // Assert
      expect(card.id, isEmpty);
      expect(card.name, "Card");
      expect(card.accountId, "account");
      expect(card.coinAcronym, "USD");
      expect(card.coinSymbol, "\$");
      expect(card.thousandSeparator, ",");
      expect(card.decimalSeparator, ".");
      expect(card.decimalPlaces, 2);
      expect(card.instatementAmount, "\$ 0.00");
      expect(card.valueSpent, "\$ 0.00");
      expect(card.percentage, "0.00%");
      expect(card.valueLimitInCents, 500000);
      expect(card.closedDate, 5);
      expect(card.dueDate, 15);
      expect(card.isActive, isTrue);
    } );

    test( 'should format zero values without decimal separator for currencies without decimal places', () {
      // Act
      final card = CardEntity.create("Card", "account", "¥ 10,000", 5, 15, jpy);

      // Assert
      expect(card.valueSpent, "¥ 0");
      expect(card.valueLimitInCents, 1000000);
      expect(card.decimalPlaces, 0);
    } );
  } );

  group( 'CardEntity amounts', () {
    test( 'should return zero percentage when the limit is zero', () {
      // Arrange
      final card = buildCard(valueLimit: 0, valueSpent: 1000);

      // Act / Assert
      expect(card.usedPercentage, 0);
    } );

    test( 'should truncate the used percentage (x100 scale)', () {
      // Arrange: 1 / 3 = 33.333...%
      final card = buildCard(valueLimit: 30000, valueSpent: 10000);

      // Act / Assert
      expect(card.usedPercentage, 3333);
    } );

    test( 'should allow a used percentage above 100% when the limit is exceeded', () {
      // Arrange
      final card = buildCard(valueLimit: 10000, valueSpent: 15000);

      // Act / Assert
      expect(card.usedPercentage, 15000);
    } );

    test( 'should format the available amount with the card currency', () {
      // Arrange
      final card = buildCard(valueSpent: 25050, coin: usd);

      // Act / Assert
      expect(card.getAvailableAmount(), "\$ 749.50");
    } );

    test( 'should parse the installment amount in minor units', () {
      // Arrange
      final card = buildCard(instatementAmount: 1999);

      // Act / Assert
      expect(card.instatementAmountInCents, 1999);
    } );
  } );

  group( 'CardEntity JSON', () {
    test( 'should persist every amount in minor units with the currency and the session user', () {
      // Arrange
      final card = buildCard(instatementAmount: 5000, coin: usd, isActive: false);

      // Act
      final json = card.toJson();

      // Assert
      expect(json["id"], "card");
      expect(json["user_id"], "uid");
      expect(json["account_id"], "account");
      expect(json["name"], "name_card");
      expect(json["coin_acronym"], "USD");
      expect(json["coin_symbol"], "\$");
      expect(json["thousand_separator"], ",");
      expect(json["decimal_separator"], ".");
      expect(json["decimal_places"], 2);
      expect(json["installment_amount"], 5000);
      expect(json["value_limit"], 100000);
      expect(json["value_spent"], 25000);
      expect(json["percentage"], 2500);
      expect(json["closed_date"], 3);
      expect(json["due_date"], 10);
      expect(json["is_active"], isFalse);
      expect(DateTime.parse(json["created_at"] as String).isUtc, isTrue);
    } );

    test( 'should leave the spent value and the percentage to the data source on update', () {
      // Arrange
      final card = buildCard(valueLimit: 200000, valueSpent: 50000);

      // Act
      final json = card.updateAmountJson();

      // Assert
      expect(json["id"], "card");
      expect(json["name"], "name_card");
      expect(json["account_id"], "account");
      expect(json["coin_acronym"], "BRL");
      expect(json["coin_symbol"], "R\$");
      expect(json["thousand_separator"], ".");
      expect(json["decimal_separator"], ",");
      expect(json["decimal_places"], 2);
      expect(json["value_limit"], 200000);
      expect(json.containsKey("installment_amount"), isFalse);
      expect(json.containsKey("value_spent"), isFalse);
      expect(json.containsKey("percentage"), isFalse);
      expect(json["closed_date"], 3);
      expect(json["due_date"], 10);
      expect(json["is_active"], isTrue);
      expect(json.containsKey("user_id"), isFalse);
      expect(DateTime.parse(json["updated_at"] as String).isUtc, isTrue);
    } );

    test( 'should only send the id and the blocked status when blocking the card', () {
      // Act
      final json = buildCard(id: "visa").blockJson();

      // Assert
      expect(json.keys, ["id", "is_active", "updated_at"]);
      expect(json["id"], "visa");
      expect(json["is_active"], isFalse);
      expect(DateTime.parse(json["updated_at"] as String).isUtc, isTrue);
    } );
  } );

  group( 'CardEntity equality', () {
    test( 'should compare by value', () {
      // Act / Assert
      expect(buildCard(), buildCard());
      expect(buildCard() == buildCard(dueDate: 20), isFalse);
      expect(buildCard().toString(), "CardEntity(card, name_card)");
    } );
  } );
}
