import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';

void main() {
  group( 'ReleaseTypeEnum', () {
    test( 'should expose one flag per kind', () {
      // Act / Assert
      expect(ReleaseTypeEnum.expense.isExpense, isTrue);
      expect(ReleaseTypeEnum.expense.isRevenue, isFalse);
      expect(ReleaseTypeEnum.revenue.isRevenue, isTrue);
      expect(ReleaseTypeEnum.revenue.isTransfer, isFalse);
      expect(ReleaseTypeEnum.transfer.isTransfer, isTrue);
      expect(ReleaseTypeEnum.transfer.isExpense, isFalse);
      expect(ReleaseTypeEnum.investment.isInvestment, isTrue);
      expect(ReleaseTypeEnum.investment.isTransfer, isFalse);
    } );

    test( 'should have a category only for expense and revenue', () {
      // Act / Assert
      expect(ReleaseTypeEnum.expense.hasCategory, isTrue);
      expect(ReleaseTypeEnum.revenue.hasCategory, isTrue);
      expect(ReleaseTypeEnum.transfer.hasCategory, isFalse);
      expect(ReleaseTypeEnum.investment.hasCategory, isFalse);
    } );

    test( 'should read the persisted name', () {
      // Act / Assert
      for ( final type in ReleaseTypeEnum.values ) {
        expect(ReleaseTypeEnum.fromName(type.key), type);
      }
      expect(ReleaseTypeEnum.fromName("card_payment"), ReleaseTypeEnum.cardPayment);
    } );

    test( 'should keep the invoice payment out of the form and of the edition', () {
      // Act / Assert
      expect(ReleaseTypeEnum.cardPayment.isCardPayment, isTrue);
      expect(ReleaseTypeEnum.cardPayment.hasCategory, isFalse);
      expect(ReleaseTypeEnum.formTypes, isNot(contains(ReleaseTypeEnum.cardPayment)));
      expect(ReleaseTypeEnum.values.where((type) => type.isEditable), [ReleaseTypeEnum.expense, ReleaseTypeEnum.revenue, ReleaseTypeEnum.transfer]);
    } );

    test( 'should refuse an unknown name (corrupted document)', () {
      // Act / Assert
      expect(() => ReleaseTypeEnum.fromName("loan"), throwsFormatException);
    } );
  } );
}
