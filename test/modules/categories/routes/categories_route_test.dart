import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/modules/categories/app/categories_page.dart';
import 'package:ithring_vest/modules/categories/routes/categories_route.dart';

import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  group( 'CategoriesPath', () {
    test( 'should expose the categories path', () {
      expect(CategoriesPath().categories, "/categories");
      expect(identical(CategoriesPath(), CategoriesPath()), isTrue);
    } );
  } );

  group( 'CategoriesRoute', () {
    test( 'should be a singleton with the categories route', () {
      expect(identical(CategoriesRoute.getInstance(), CategoriesRoute.getInstance()), isTrue);
      expect(CategoriesRoute.getInstance().routes, hasLength(1));
    } );

    testWidgets( 'should build the CategoriesPage for the categories path', ( tester ) async {
      // Arrange / Act
      await pumpRouterApp(tester, routes: CategoriesRoute.getInstance().routes, initialLocation: CategoriesPath().categories);

      // Assert
      expect(find.byType(CategoriesPage), findsOneWidget);
    } );
  } );
}
