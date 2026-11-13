import 'package:ithring_vest/core/domain/entities/category_entity.dart';

/// Kind of a category, chosen when it is created (fixed afterwards).
enum CategoryTypeEnum {
  revenue,
  essential,
  nonEssential;

  bool get isRevenue => this == CategoryTypeEnum.revenue;

  bool get isEssentialExpense => this == CategoryTypeEnum.essential;

  static CategoryTypeEnum of( CategoryEntity category ) {
    if ( category.isRevenue ) {
      return CategoryTypeEnum.revenue;
    }

    if ( category.isEssentialExpense ) {
      return CategoryTypeEnum.essential;
    }

    return CategoryTypeEnum.nonEssential;
  }
}
