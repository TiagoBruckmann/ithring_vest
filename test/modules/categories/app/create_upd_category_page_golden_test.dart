@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/modules/categories/routes/categories_route.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(env.categoryUseCase.getUserCategories).thenAnswer((_) async => right(sampleUserCategories()));
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'CreateUpdCategoryPage golden creating a category (${mode.name})', ( tester ) async {
      await pumpRouterApp(tester, routes: CategoriesRoute.getInstance().routes, initialLocation: CategoriesPath().addCategory, themeMode: mode);

      await expectGolden(tester, "create_upd_category_page", mode);
    } );

    testWidgets( 'CreateUpdCategoryPage golden editing a category (${mode.name})', ( tester ) async {
      await pumpRouterApp(tester, routes: CategoriesRoute.getInstance().routes, initialLocation: CategoriesPath().addCategory, initialExtra: sampleUserCategories()[1], themeMode: mode);

      await expectGolden(tester, "create_upd_category_page_edit", mode);
    } );
  }
}
