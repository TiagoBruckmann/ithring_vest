import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';

void main() {
  group( 'UserEntity register steps', () {
    final steps = {
      StepMissingEnum.categories.name: StepMissingEnum.categoriesSelected.name,
      StepMissingEnum.categoriesSelected.name: StepMissingEnum.accounts.name,
      StepMissingEnum.accounts.name: StepMissingEnum.creditCard.name,
      StepMissingEnum.creditCard.name: "",
    };

    for ( final entry in steps.entries ) {
      test( 'should go from "${entry.key}" to "${entry.value}"', () {
        final user = buildUser(stepMissing: entry.key, isRegisterFinished: false);

        final json = user.updStatusRegisterJson();
        final advanced = user.advanceRegisterStep();

        expect(json["step_missing"], entry.value);
        expect(json["is_register_finished"], entry.value.isEmpty);
        expect(advanced.stepMissing, entry.value);
        expect(advanced.isRegisterFinished, entry.value.isEmpty);
      } );
    }

    test( 'should finish the register from any step when the credit card is skipped', () {
      final user = buildUser(stepMissing: StepMissingEnum.creditCard.name, isRegisterFinished: false);

      final json = user.finishRegisterJson();

      expect(json["step_missing"], "");
      expect(json["is_register_finished"], isTrue);
    } );

    test( 'should persist dates in UTC', () {
      final json = buildUser().updStatusRegisterJson();

      expect(( json["updated_at"] as String ).endsWith("Z"), isTrue);
    } );

    test( 'should persist the finish date in UTC', () {
      final json = buildUser().finishRegisterJson();

      expect(DateTime.parse(json["updated_at"] as String).isUtc, isTrue);
    } );
  } );

  group( 'UserEntity factories', () {
    test( 'should create an empty user with the default balance and settings', () {
      // Act
      final user = UserEntity.empty();

      // Assert
      expect(user.id, isEmpty);
      expect(user.coinAcronym, isEmpty);
      expect(user.decimalPlaces, 2);
      expect(user.stepMissing, isEmpty);
      expect(user.isRegisterFinished, isFalse);
      expect(user.financialBalance, const UserFinancialBalanceEntity(50, 30, 20));
      expect(user.settings, const UserSettingsEntity(6));
    } );

    test( 'should register a user with the chosen currency starting at the categories step', () {
      // Act
      final user = UserEntity.register("Eragon", "eragon@example.com", usd);

      // Assert
      expect(user.id, isEmpty);
      expect(user.name, "Eragon");
      expect(user.email, "eragon@example.com");
      expect(user.coinAcronym, "USD");
      expect(user.coinSymbol, "\$");
      expect(user.thousandSeparator, ",");
      expect(user.decimalSeparator, ".");
      expect(user.decimalPlaces, 2);
      expect(user.stepMissing, StepMissingEnum.categories.name);
      expect(user.isRegisterFinished, isFalse);
      expect(user.oldBalance, 0);
    } );
  } );

  group( 'UserEntity.copyWith', () {
    test( 'should keep every field when nothing is informed', () {
      // Arrange
      final user = buildUser();

      // Act / Assert
      expect(user.copyWith(), user);
    } );

    test( 'should replace the financial balance, step and register status', () {
      // Arrange
      const balance = UserFinancialBalanceEntity(60, 20, 20);

      // Act
      final copy = buildUser().copyWith(financialBalance: balance, stepMissing: "accounts", isRegisterFinished: false);

      // Assert
      expect(copy.financialBalance, balance);
      expect(copy.stepMissing, "accounts");
      expect(copy.isRegisterFinished, isFalse);
      expect(copy.coinAcronym, "BRL");
    } );
  } );

  group( 'UserEntity JSON', () {
    test( 'should register the user with the 50/30/20 balance and 6 months of reserve', () {
      // Arrange
      final user = UserEntity.register("Eragon", "eragon@example.com", jpy);

      // Act
      final json = user.registerUserToJson("new_uid");

      // Assert
      expect(json["id"], "new_uid");
      expect(json["name"], "Eragon");
      expect(json["photo_url"], "");
      expect(json["email"], "eragon@example.com");
      expect(json["coin_acronym"], "JPY");
      expect(json["coin_symbol"], "¥");
      expect(json["thousand_separator"], ",");
      expect(json["decimal_separator"], ".");
      expect(json["decimal_places"], 0);
      expect(json["step_missing"], "categories");
      expect(json["financial_balance"], {"essential_expenses": 50, "non_essential_expenses": 30, "investments": 20});
      expect(json["settings"], {"qtd_months_emergency_reserve": 6});
      expect(json["old_balance"], 0);
      expect(json["is_register_finished"], isFalse);
      expect(DateTime.parse(json["created_at"] as String).isUtc, isTrue);
      expect(json["updated_at"], "");
    } );

    test( 'should update the user with the current balance and settings', () {
      // Arrange
      final user = UserEntity(
        id: "uid",
        photoUrl: "photo",
        name: "Murtagh",
        email: "murtagh@example.com",
        coinAcronym: "BRL",
        coinSymbol: "R\$",
        thousandSeparator: ".",
        decimalSeparator: ",",
        stepMissing: "",
        financialBalance: const UserFinancialBalanceEntity(60, 25, 15),
        settings: const UserSettingsEntity(12),
        oldBalance: 1999,
        isRegisterFinished: true,
        decimalPlaces: 2,
        createdAt: DateTime.utc(2024, 5, 10),
      );

      // Act
      final json = user.updUserToJson();

      // Assert
      expect(json["id"], "uid");
      expect(json["photo_url"], "photo");
      expect(json["name"], "Murtagh");
      expect(json["email"], "murtagh@example.com");
      expect(json["coin_acronym"], "BRL");
      expect(json["coin_symbol"], "R\$");
      expect(json["thousand_separator"], ".");
      expect(json["decimal_separator"], ",");
      expect(json["decimal_places"], 2);
      expect(json["financial_balance"], {"essential_expenses": 60, "non_essential_expenses": 25, "investments": 15});
      expect(json["settings"], {"qtd_months_emergency_reserve": 12});
      expect(json["old_balance"], 1999);
      expect(json.containsKey("step_missing"), isFalse);
      expect(DateTime.parse(json["updated_at"] as String).isUtc, isTrue);
    } );

    test( 'should always register the default balance even when the entity has another one', () {
      // Act / Assert
      expect(const UserFinancialBalanceEntity(70, 20, 10).register503020(), {"essential_expenses": 50, "non_essential_expenses": 30, "investments": 20});
      expect(const UserSettingsEntity(3).registerDefault(), {"qtd_months_emergency_reserve": 6});
    } );
  } );

  group( 'UserEntity equality and description', () {
    test( 'should compare by value and describe only non sensitive data', () {
      // Arrange
      final user = buildUser();

      // Act / Assert
      expect(user, buildUser());
      expect(user == buildUser(id: "other"), isFalse);
      expect(user.toString(), "UserEntity(uid, BRL)");
      expect(user.toString().contains(user.email), isFalse);
    } );

    test( 'should describe the balance and settings', () {
      // Act / Assert
      expect(UserFinancialBalanceEntity.default503020().toString(), "UserFinancialBalanceEntity(essentialExpenses: 50, nonEssentialExpenses: 30, investments: 20)");
      expect(UserSettingsEntity.defaultSettings().toString(), "UserSettingsEntity(qtdMonthsEmergencyReserve: 6)");
      expect(UserSettingsEntity.defaultSettings() == const UserSettingsEntity(3), isFalse);
      expect(UserFinancialBalanceEntity.default503020() == const UserFinancialBalanceEntity(50, 30, 10), isFalse);
    } );
  } );

  group( 'UserFinancialBalanceEntity rules', () {
    test( 'should add the three groups up', () {
      expect(const UserFinancialBalanceEntity(55, 25, 15).sum, 95);
    } );

    test( 'should be complete and valid only when the groups add up to 100%', () {
      expect(UserFinancialBalanceEntity.default503020().isComplete, isTrue);
      expect(UserFinancialBalanceEntity.default503020().isValid, isTrue);
      expect(const UserFinancialBalanceEntity(60, 30, 20).isComplete, isFalse);
      expect(const UserFinancialBalanceEntity(60, 30, 20).isValid, isFalse);
      expect(const UserFinancialBalanceEntity(100, 0, 0).isValid, isTrue);
    } );

    test( 'should not be valid with a group out of 0%..100%, even adding up to 100%', () {
      expect(const UserFinancialBalanceEntity(110, -10, 0).isComplete, isTrue);
      expect(const UserFinancialBalanceEntity(110, -10, 0).isValid, isFalse);
    } );

    test( 'should recognize the recommended model by value', () {
      expect(UserFinancialBalanceEntity.default503020().isRecommended, isTrue);
      expect(const UserFinancialBalanceEntity(50.0, 30.0, 20.0).isRecommended, isTrue);
      expect(const UserFinancialBalanceEntity(55, 25, 20).isRecommended, isFalse);
      expect(const UserFinancialBalanceEntity(50, 25, 25).isRecommended, isFalse);
      expect(const UserFinancialBalanceEntity(50, 30, 15).isRecommended, isFalse);
    } );

    test( 'should copy only the informed groups', () {
      final balance = UserFinancialBalanceEntity.default503020();

      expect(balance.copyWith(essentialExpenses: 60), const UserFinancialBalanceEntity(60, 30, 20));
      expect(balance.copyWith(nonEssentialExpenses: 20), const UserFinancialBalanceEntity(50, 20, 20));
      expect(balance.copyWith(investments: 30), const UserFinancialBalanceEntity(50, 30, 30));
      expect(balance.copyWith(), balance);
    } );
  } );

  group( 'UserEntity financial strategy', () {
    test( 'should build the update with the strategy and the UTC update date', () {
      final json = buildUser().updFinancialBalanceJson(const UserFinancialBalanceEntity(60, 25, 15));

      expect(json["financial_balance"], {"essential_expenses": 60, "non_essential_expenses": 25, "investments": 15});
      expect(DateTime.parse(json["updated_at"] as String).isUtc, isTrue);
      expect(json.keys, unorderedEquals(["financial_balance", "updated_at"]));
    } );

    test( 'should copy the user with another strategy', () {
      final user = buildUser().copyWith(financialBalance: const UserFinancialBalanceEntity(60, 25, 15));

      expect(user.financialBalance, const UserFinancialBalanceEntity(60, 25, 15));
      expect(user.copyWith().financialBalance, const UserFinancialBalanceEntity(60, 25, 15));
    } );
  } );

  group( 'UserEntity main currency', () {
    test( 'should build the update with every field of the currency and the UTC update date', () {
      // Act
      final json = buildUser().updCoinJson(usd);

      // Assert
      expect(json["coin_acronym"], "USD");
      expect(json["coin_symbol"], "\$");
      expect(json["thousand_separator"], ",");
      expect(json["decimal_separator"], ".");
      expect(json["decimal_places"], 2);
      expect(DateTime.parse(json["updated_at"] as String).isUtc, isTrue);
      expect(json.keys, unorderedEquals(["coin_acronym", "coin_symbol", "thousand_separator", "decimal_separator", "decimal_places", "updated_at"]));
    } );

    test( 'should copy the user with another currency and keep the rest', () {
      // Arrange
      final user = buildUser();

      // Act
      final updated = user.copyWith(coin: jpy);

      // Assert
      expect(updated.coinAcronym, "JPY");
      expect(updated.coinSymbol, "¥");
      expect(updated.thousandSeparator, ",");
      expect(updated.decimalSeparator, ".");
      expect(updated.decimalPlaces, 0);
      expect(updated.id, user.id);
      expect(updated.name, user.name);
      expect(updated.createdAt, user.createdAt);
      expect(updated.financialBalance, user.financialBalance);
    } );

    test( 'should keep the currency when no other is given', () {
      // Act
      final user = buildUser().copyWith(stepMissing: "");

      // Assert
      expect(user.coinAcronym, "BRL");
      expect(user.decimalPlaces, 2);
    } );
  } );

  group( 'UserEntity creation date', () {
    test( 'should save the creation date of the register in UTC', () {
      // Arrange
      final user = UserEntity.register("Murtagh", "murtagh@example.com", brl);

      // Act
      final json = user.registerUserToJson("uid");

      // Assert
      expect(user.createdAt.isUtc, isTrue);
      expect(DateTime.parse(json["created_at"] as String), user.createdAt);
    } );

    test( 'should compare users by the creation date', () {
      // Arrange
      final user = buildUser();

      // Assert
      expect(user, buildUser());
      expect(UserEntity.empty().createdAt, DateTime.utc(1970));
    } );
  } );

  group( 'UserEntity account deletion', () {
    test( 'should clear the personal data and mark the document as deleted', () {
      // Act
      final json = UserEntity.deleteAccountJson();

      // Assert
      expect(json["name"], isEmpty);
      expect(json["email"], isEmpty);
      expect(json["photo_url"], isEmpty);
      expect(json["is_deleted"], isTrue);
      expect(DateTime.parse(json["deleted_at"] as String).isUtc, isTrue);
      expect(json["updated_at"], json["deleted_at"]);
      expect(json.keys, unorderedEquals(["name", "email", "photo_url", "is_deleted", "deleted_at", "updated_at"]));
    } );
  } );
}
