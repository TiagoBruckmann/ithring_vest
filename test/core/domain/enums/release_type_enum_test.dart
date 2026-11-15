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
    } );

    test( 'should read the persisted name', () {
      // Act / Assert
      for ( final type in ReleaseTypeEnum.values ) {
        expect(ReleaseTypeEnum.fromName(type.name), type);
      }
    } );

    test( 'should refuse an unknown name (corrupted document)', () {
      // Act / Assert
      expect(() => ReleaseTypeEnum.fromName("investment"), throwsFormatException);
    } );
  } );
}
