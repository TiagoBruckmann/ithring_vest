import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';

import '../../../helpers/fixtures/domain_fixtures.dart';

void main() {
  group( 'TypeAccountEntity', () {
    test( 'should create an empty, unselected and non investment type', () {
      // Act
      const create = TypeAccountEntity.empty;
      final type = create();

      // Assert
      expect(type.id, isEmpty);
      expect(type.name, isEmpty);
      expect(type.decimalPlaces, 2);
      expect(type.isSelected, isFalse);
      expect(type.isInvestmentAccount, isFalse);
      expect(type.icon, isNull);
      expect(type.rate, isNull);
    } );

    test( 'should keep every field when copying without changes', () {
      // Arrange
      final type = buildTypeAccount(isSelected: true, isInvestmentAccount: true);

      // Act
      final copy = type.copyWith();

      // Assert
      expect(copy, type);
      expect(copy.icon, testIcon);
      expect(copy.rate, 1.5);
    } );

    test( 'should change selection and investment flag', () {
      // Arrange
      final type = buildTypeAccount();

      // Act
      final copy = type.copyWith(isSelected: true, isInvestmentAccount: true);

      // Assert
      expect(copy.isSelected, isTrue);
      expect(copy.isInvestmentAccount, isTrue);
      expect(copy.id, type.id);
      expect(copy.name, type.name);
      expect(copy.decimalPlaces, type.decimalPlaces);
    } );

    test( 'should keep the quantity precision of crypto types (not a currency precision)', () {
      // Arrange
      const ethereum = TypeAccountEntity(id: "eth", name: "default_type_account.ethereum", decimalPlaces: 18, isInvestmentAccount: true);

      // Act / Assert
      expect(ethereum.copyWith(isSelected: true).decimalPlaces, 18);
    } );

    test( 'should compare by value', () {
      // Act / Assert
      expect(buildTypeAccount(), buildTypeAccount());
      expect(buildTypeAccount() == buildTypeAccount(isSelected: true), isFalse);
      expect(buildTypeAccount().toString(), "TypeAccountEntity(checking, default_type_account.checking_account)");
    } );
  } );
}
