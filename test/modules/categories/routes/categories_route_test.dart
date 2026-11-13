import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/modules/categories/app/categories_page.dart';
import 'package:ithring_vest/modules/categories/app/create_upd_category_page.dart';
import 'package:ithring_vest/modules/categories/routes/categories_route.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  group( 'CategoriesPath', () {
    test( 'should expose the categories paths', () {
      expect(CategoriesPath().categories, "/categories");
      expect(CategoriesPath().addCategory, "/add-category");
      expect(identical(CategoriesPath(), CategoriesPath()), isTrue);
    } );
  } );

  group( 'CategoriesRoute', () {
    test( 'should be a singleton with the categories routes', () {
      expect(identical(CategoriesRoute.getInstance(), CategoriesRoute.getInstance()), isTrue);
      expect(CategoriesRoute.getInstance().routes, hasLength(2));
    } );

    testWidgets( 'should build the CategoriesPage for the categories path', ( tester ) async {
      // Arrange / Act
      await pumpRouterApp(tester, routes: CategoriesRoute.getInstance().routes, initialLocation: CategoriesPath().categories);

      // Assert
      expect(find.byType(CategoriesPage), findsOneWidget);
    } );

    testWidgets( 'should build the CreateUpdCategoryPage with the category passed as extra', ( tester ) async {
      // Arrange
      final category = sampleUserCategories().first;

      // Act
      await pumpRouterApp(tester, routes: CategoriesRoute.getInstance().routes, initialLocation: CategoriesPath().addCategory, initialExtra: category);

      // Assert
      expect(tester.widget<CreateUpdCategoryPage>(find.byType(CreateUpdCategoryPage)).category, category);
    } );

    testWidgets( 'should build the CreateUpdCategoryPage without category to create one', ( tester ) async {
      // Arrange / Act
      await pumpRouterApp(tester, routes: CategoriesRoute.getInstance().routes, initialLocation: CategoriesPath().addCategory);

      // Assert
      expect(tester.widget<CreateUpdCategoryPage>(find.byType(CreateUpdCategoryPage)).category, isNull);
    } );
  } );
}
