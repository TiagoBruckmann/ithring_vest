import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/session.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/domain_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';

void main() {
  setUp( () {
    Session.user = buildUser();
  } );

  group( 'AccountEntity.empty', () {
    test( 'should be an independent account without balance nor currency', () {
      // Arrange / Act
      const create = AccountEntity.empty;
      final account = create();

      // Assert
      expect(account.id, isEmpty);
      expect(account.name, "fields.father_account.hint");
      expect(account.coinAcronym, isEmpty);
      expect(account.isChild, isFalse);
      expect(account.hasChildren, isFalse);
      expect(account.decimalPlaces, 2);
      expect(account.totalAmount, 0);
    } );
  } );

  group( 'AccountEntity.createAccount', () {
    test( 'should copy every currency field and the type account data', () {
      // Arrange
      final typeAccount = buildTypeAccount(name: "default_type_account.bitcoin", isInvestmentAccount: true);

      // Act
      final account = AccountEntity.createAccount("Wallet", "\$ 1,000.50", usd, typeAccount, isDefaultAccount: true, qtdStock: 0.5, father: "father");

      // Assert
      expect(account.name, "Wallet");
      expect(account.typeAccount, "default_type_account.bitcoin");
      expect(account.isInvestmentAccount, isTrue);
      expect(account.isDefault, isTrue);
      expect(account.isBlocked, isFalse);
      expect(account.qtdStock, 0.5);
      expect(account.icon, testIcon);
      expect(account.father, "father");
      expect(account.coinAcronym, "USD");
      expect(account.coinSymbol, "\$");
      expect(account.thousandSeparator, ",");
      expect(account.decimalSeparator, ".");
      expect(account.decimalPlaces, 2);
      expect(account.amountInCents, 100050);
      expect(account.oldBalanceInCents, 0);
    } );

    test( 'should create an independent, non default account by default', () {
      // Act
      final account = AccountEntity.createAccount("Bank", "R\$ 0,00", brl, buildTypeAccount());

      // Assert
      expect(account.isDefault, isFalse);
      expect(account.isChild, isFalse);
      expect(account.qtdStock, 0);
    } );

    test( 'should keep values as value x 100 for currencies without decimal places', () {
      // Act
      final account = AccountEntity.createAccount("Yen", "¥ 1,000", jpy, buildTypeAccount());

      // Assert
      expect(account.oldBalance, "¥ 0");
      expect(account.amountInCents, 100000);
      expect(account.decimalPlaces, 0);
    } );
  } );

  group( 'AccountEntity getters', () {
    test( 'should parse a large balance with the account currency separators', () {
      // Arrange
      final account = buildAccount(amount: 99999999999, coin: usd);

      // Act / Assert
      expect(account.amount, "\$ 999,999,999.99");
      expect(account.amountInCents, 99999999999);
    } );

    test( 'should identify the emergency reserve by type, ignoring spaces', () {
      // Arrange
      final reserve = buildAccount(typeAccount: " ${AccountEntity.emergencyReserveType} ");
      final checking = buildAccount();

      // Act / Assert
      expect(reserve.isEmergencyReserve, isTrue);
      expect(checking.isEmergencyReserve, isFalse);
    } );

    test( 'should be a child only when the father is filled', () {
      // Act / Assert
      expect(buildAccount(father: "main").isChild, isTrue);
      expect(buildAccount(father: "  ").isChild, isFalse);
    } );

    test( 'should list account children before investment children', () {
      // Arrange
      final child = buildAccount(id: "child");
      final investment = buildAccount(id: "investment", isInvestmentAccount: true);
      final father = buildAccount(id: "father").copyWith(accountsChildren: [child], investmentChildren: [investment]);

      // Act / Assert
      expect(father.hasChildren, isTrue);
      expect(father.allChildren, [child, investment]);
    } );

    test( 'should build the deactivation json with only the id, the blocked flag and the UTC update date', () {
      // Act
      final json = buildAccount(id: "child", amount: 5000).blockJson();

      // Assert
      expect(json.keys, unorderedEquals(["id", "is_blocked", "updated_at"]));
      expect(json["id"], "child");
      expect(json["is_blocked"], isTrue);
      expect(DateTime.parse(json["updated_at"] as String).isUtc, isTrue);
    } );

    test( 'should have children when only investment children exist', () {
      // Arrange
      final father = buildAccount().copyWith(investmentChildren: [buildAccount(id: "investment")]);

      // Act / Assert
      expect(father.hasChildren, isTrue);
    } );

    test( 'should format values with the account currency', () {
      // Act / Assert
      expect(buildAccount(coin: jpy).formatAmount(100000), "¥ 1,000");
      expect(buildAccount().formatAmount(0), "R\$ 0,00");
    } );
  } );

  group( 'AccountEntity.copyWith', () {
    test( 'should keep every field when nothing is informed', () {
      // Arrange
      final account = buildAccount(id: "main", amount: 1999, father: "father", coin: usd).copyWith(
        icon: testIcon,
        childrenAmount: 1,
        investmentAmount: 2,
        totalAmount: 3,
        accountsChildren: [buildAccount(id: "child")],
      );

      // Act
      final copy = account.copyWith();

      // Assert
      expect(copy, account);
      expect(copy.coinAcronym, "USD");
      expect(copy.decimalPlaces, 2);
      expect(copy.accountsChildren, hasLength(1));
    } );

    test( 'should replace the informed fields and format amounts with the new currency', () {
      // Arrange
      final account = buildAccount(id: "main");

      // Act
      final copy = account.copyWith(
        name: "New",
        coin: jpy,
        typeAccount: "type",
        isDefault: true,
        isInvestmentAccount: true,
        isBlocked: true,
        amount: 100000,
        oldBalance: 50000,
        qtdStock: 2.5,
        father: "father",
        investmentAmount: 10,
        childrenAmount: 20,
        totalAmount: 30,
      );

      // Assert
      expect(copy.id, "main");
      expect(copy.name, "New");
      expect(copy.coinAcronym, "JPY");
      expect(copy.coinSymbol, "¥");
      expect(copy.decimalPlaces, 0);
      expect(copy.typeAccount, "type");
      expect(copy.isDefault, isTrue);
      expect(copy.isInvestmentAccount, isTrue);
      expect(copy.isBlocked, isTrue);
      expect(copy.amount, "¥ 1,000");
      expect(copy.amountInCents, 100000);
      expect(copy.oldBalanceInCents, 50000);
      expect(copy.qtdStock, 2.5);
      expect(copy.father, "father");
      expect(copy.investmentAmount, 10);
      expect(copy.childrenAmount, 20);
      expect(copy.totalAmount, 30);
    } );
  } );

  group( 'AccountEntity JSON', () {
    test( 'should persist the balance in minor units with the currency and the session user', () {
      // Arrange
      final account = buildAccount(id: "main", amount: 1999, father: "father", coin: usd).copyWith(icon: testIcon, qtdStock: 1.5);

      // Act
      final json = account.toJson();

      // Assert
      expect(json["id"], "main");
      expect(json["user_id"], "uid");
      expect(json["name"], "name_main");
      expect(json["coin_acronym"], "USD");
      expect(json["coin_symbol"], "\$");
      expect(json["thousand_separator"], ",");
      expect(json["decimal_separator"], ".");
      expect(json["decimal_places"], 2);
      expect(json["type_account"], "default_type_account.checking_account");
      expect(json["is_default"], isFalse);
      expect(json["is_blocked"], isFalse);
      expect(json["is_investment_account"], isFalse);
      expect(json["icon"], testIcon.codePoint);
      expect(json["icon_font_family"], testIcon.fontFamily);
      expect(json["icon_color"], testIcon.color);
      expect(json["amount"], 1999);
      expect(json["old_balance"], 0);
      expect(json["qtd_stock"], 1.5);
      expect(json["father"], "father");
      expect(DateTime.parse(json["created_at"] as String).isUtc, isTrue);
    } );

    test( 'should persist null icon fields when the account has no icon', () {
      // Act
      final json = buildAccount().toJson();

      // Assert
      expect(json["icon"], isNull);
      expect(json["icon_font_family"], isNull);
      expect(json["icon_color"], isNull);
    } );

    test( 'should only send the editable fields on update', () {
      // Arrange
      final account = buildAccount(id: "main", amount: 500, father: "father");

      // Act
      final json = account.updateJson();

      // Assert
      // Name, father and currency cannot be changed after the account is created.
      expect(json.keys, ["id", "amount", "is_blocked", "qtd_stock", "rate", "updated_at"]);
      expect(json["amount"], 500);
      expect(DateTime.parse(json["updated_at"] as String).isUtc, isTrue);
    } );
  } );

  group( 'AccountEntity equality', () {
    test( 'should compare by value and describe the children quantity', () {
      // Arrange
      final account = buildAccount(id: "main").copyWith(accountsChildren: [buildAccount(id: "child")]);

      // Act / Assert
      expect(account, buildAccount(id: "main").copyWith(accountsChildren: [buildAccount(id: "child")]));
      expect(account == buildAccount(id: "other"), isFalse);
      expect(account.toString(), "AccountEntity(main, qtd_investments: 0, qtd_children: 1)");
    } );
  } );
}
