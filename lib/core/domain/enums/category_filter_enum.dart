import 'package:ithring_vest/core/domain/entities/category_entity.dart';

/// Filters of the categories list, based only on the kinds the category model has.
enum CategoryFilterEnum {
  all,
  essential,
  nonEssential,
  revenue;

  bool matches( CategoryEntity category ) {
    return switch ( this ) {
      CategoryFilterEnum.all => true,
      CategoryFilterEnum.essential => !category.isRevenue && category.isEssentialExpense,
      CategoryFilterEnum.nonEssential => !category.isRevenue && !category.isEssentialExpense,
      CategoryFilterEnum.revenue => category.isRevenue,
    };
  }

  /// Categories of this filter whose displayed name contains [query], ignoring case.
  /// [displayName] resolves the name shown to the user (default categories store an i18n key).
  List<CategoryEntity> apply( List<CategoryEntity> categories, { required String Function( String name ) displayName, String query = "" }) {
    final search = query.trim().toLowerCase();

    return categories
        .where(matches)
        .where((category) => search.isEmpty || displayName(category.name).toLowerCase().contains(search))
        .toList();
  }
}
