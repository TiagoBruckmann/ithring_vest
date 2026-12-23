@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/categories/app/categories_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'CategoriesPage golden with the categories listed (${mode.name})', ( tester ) async {
      when(env.categoryUseCase.getUserCategories).thenAnswer((_) async => right(sampleUserCategories()));
      await pumpApp(tester, const CategoriesPage(), themeMode: mode);

      await expectGolden(tester, "categories_page", mode);
    } );

    testWidgets( 'CategoriesPage golden with the search and no result (${mode.name})', ( tester ) async {
      when(env.categoryUseCase.getUserCategories).thenAnswer((_) async => right(sampleUserCategories()));
      await pumpApp(tester, const CategoriesPage(), themeMode: mode);
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), "xyz");
      await tester.pumpAndSettle();

      await expectGolden(tester, "categories_page_empty", mode);
    } );

    testWidgets( 'CategoriesPage golden with the load error (${mode.name})', ( tester ) async {
      when(env.categoryUseCase.getUserCategories).thenAnswer((_) async => left<Failure, List<CategoryEntity>>(ServerFailure("toast.error.server")));
      await pumpApp(tester, const CategoriesPage(), themeMode: mode);
      await dismissToasts(tester);

      await expectGolden(tester, "categories_page_error", mode);
    } );

    testWidgets( 'CategoriesPage golden on the goals tab (${mode.name})', ( tester ) async {
      when(env.categoryUseCase.getUserCategories).thenAnswer((_) async => right(sampleUserCategories()));
      when(env.accountUseCase.getUserAccounts).thenAnswer((_) async => right(<AccountEntity>[sampleAccount(id: "account", amount: 250000)]));
      when(env.goalUseCase.getGoals).thenAnswer((_) async => right([
        buildGoal(id: "trip", deadline: DateTime.utc(2027, 6, 30, 12)),
        buildGoal(id: "car", name: "Car", monthlyContribution: 0),
      ]));
      await env.accountMobx.getAccounts();
      await env.goalMobx.getGoals();
      await pumpApp(tester, const CategoriesPage(initialTab: CategoriesPage.goalsTabIndex), themeMode: mode);

      await expectGolden(tester, "categories_page_goals", mode);
    } );

    testWidgets( 'CategoriesPage golden on the goals tab without goals (${mode.name})', ( tester ) async {
      when(env.categoryUseCase.getUserCategories).thenAnswer((_) async => right(sampleUserCategories()));
      await env.goalMobx.getGoals();
      await pumpApp(tester, const CategoriesPage(initialTab: CategoriesPage.goalsTabIndex), themeMode: mode);

      await expectGolden(tester, "categories_page_goals_empty", mode);
    } );
  }
}
