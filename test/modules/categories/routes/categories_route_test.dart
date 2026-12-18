import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/modules/categories/app/categories_page.dart';
import 'package:ithring_vest/modules/categories/app/create_upd_category_page.dart';
import 'package:ithring_vest/modules/categories/app/goal_form_page.dart';
import 'package:ithring_vest/modules/categories/routes/categories_route.dart';

import '../../../helpers/fixtures/financial_health_fixtures.dart';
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
      expect(CategoriesPath().goalForm, "/goal-form");
      expect(CategoriesPath().goals, "/categories?tab=goals");
      expect(identical(CategoriesPath(), CategoriesPath()), isTrue);
    } );
  } );

  group( 'CategoriesRoute', () {
    test( 'should be a singleton with the categories routes', () {
      expect(identical(CategoriesRoute.getInstance(), CategoriesRoute.getInstance()), isTrue);
      expect(CategoriesRoute.getInstance().routes, hasLength(3));
    } );

    testWidgets( 'should build the CategoriesPage for the categories path', ( tester ) async {
      // Arrange / Act
      await pumpRouterApp(tester, routes: CategoriesRoute.getInstance().routes, initialLocation: CategoriesPath().categories);

      // Assert
      expect(tester.widget<CategoriesPage>(find.byType(CategoriesPage)).initialTab, CategoriesPage.categoriesTabIndex);
    } );

    testWidgets( 'should open the CategoriesPage on the goals tab with the tab query parameter', ( tester ) async {
      // Arrange: loaded goals, so the tab does not keep a spinner running.
      await env.goalMobx.getGoals();

      // Act
      await pumpRouterApp(tester, routes: CategoriesRoute.getInstance().routes, initialLocation: CategoriesPath().goals);

      // Assert
      expect(tester.widget<CategoriesPage>(find.byType(CategoriesPage)).initialTab, CategoriesPage.goalsTabIndex);
    } );

    testWidgets( 'should build the GoalFormPage with the goal passed as extra', ( tester ) async {
      // Arrange
      final goal = buildGoal();

      // Act
      await pumpRouterApp(tester, routes: CategoriesRoute.getInstance().routes, initialLocation: CategoriesPath().goalForm, initialExtra: goal);

      // Assert
      expect(tester.widget<GoalFormPage>(find.byType(GoalFormPage)).goal, goal);
    } );

    testWidgets( 'should build the GoalFormPage without goal when the extra is not a goal', ( tester ) async {
      // Arrange / Act
      await pumpRouterApp(tester, routes: CategoriesRoute.getInstance().routes, initialLocation: CategoriesPath().goalForm, initialExtra: "not a goal");

      // Assert
      expect(tester.widget<GoalFormPage>(find.byType(GoalFormPage)).goal, isNull);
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
