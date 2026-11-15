import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/category_filter_enum.dart';

import '../../../helpers/fixtures/domain_fixtures.dart';

void main() {
  final revenue = buildCategory(id: "salary", isRevenue: true, isEssentialExpense: false);
  final essential = buildCategory(id: "house");
  final nonEssential = buildCategory(id: "fun", isEssentialExpense: false);
  // Legacy data: a revenue flagged as essential is still a revenue.
  final essentialRevenue = buildCategory(id: "bonus", isRevenue: true);
  final categories = [revenue, essential, nonEssential, essentialRevenue];

  String upper( String name ) => name.toUpperCase();

  group( 'CategoryFilterEnum.matches', () {
    test( 'should keep every category in all', () {
      expect(categories.where(CategoryFilterEnum.all.matches), categories);
    } );

    test( 'should keep only the essential expenses', () {
      expect(categories.where(CategoryFilterEnum.essential.matches), [essential]);
    } );

    test( 'should keep only the non essential expenses', () {
      expect(categories.where(CategoryFilterEnum.nonEssential.matches), [nonEssential]);
    } );

    test( 'should keep only the revenues', () {
      expect(categories.where(CategoryFilterEnum.revenue.matches), [revenue, essentialRevenue]);
    } );
  } );

  group( 'CategoryFilterEnum.apply', () {
    test( 'should return the filtered categories when there is no query', () {
      // Act
      final result = CategoryFilterEnum.essential.apply(categories, displayName: upper);

      // Assert
      expect(result, [essential]);
    } );

    test( 'should search the displayed name ignoring case and surrounding spaces', () {
      // Act
      final result = CategoryFilterEnum.all.apply(categories, displayName: upper, query: "  hOuS ");

      // Assert
      expect(result, [essential]);
    } );

    test( 'should combine the filter and the query', () {
      // Act
      final result = CategoryFilterEnum.revenue.apply(categories, displayName: upper, query: "house");

      // Assert
      expect(result, isEmpty);
    } );

    test( 'should use the displayed name instead of the stored one', () {
      // Act
      final result = CategoryFilterEnum.all.apply(categories, displayName: ( _ ) => "Moradia", query: "mora");

      // Assert
      expect(result, categories);
    } );
  } );
}
