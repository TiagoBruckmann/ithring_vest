import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/category_type_enum.dart';

import '../../../helpers/fixtures/domain_fixtures.dart';

void main() {
  group( 'CategoryTypeEnum', () {
    test( 'should expose the flags persisted in the category', () {
      expect(CategoryTypeEnum.revenue.isRevenue, isTrue);
      expect(CategoryTypeEnum.revenue.isEssentialExpense, isFalse);
      expect(CategoryTypeEnum.essential.isRevenue, isFalse);
      expect(CategoryTypeEnum.essential.isEssentialExpense, isTrue);
      expect(CategoryTypeEnum.nonEssential.isRevenue, isFalse);
      expect(CategoryTypeEnum.nonEssential.isEssentialExpense, isFalse);
    } );

    test( 'should read the kind of a category, revenue first', () {
      expect(CategoryTypeEnum.of(buildCategory(isRevenue: true, isEssentialExpense: false)), CategoryTypeEnum.revenue);
      expect(CategoryTypeEnum.of(buildCategory(isRevenue: true)), CategoryTypeEnum.revenue);
      expect(CategoryTypeEnum.of(buildCategory()), CategoryTypeEnum.essential);
      expect(CategoryTypeEnum.of(buildCategory(isEssentialExpense: false)), CategoryTypeEnum.nonEssential);
    } );
  } );
}
