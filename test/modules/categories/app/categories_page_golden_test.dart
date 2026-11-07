@Tags( ['golden'] )
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/categories/app/categories_page.dart';
import 'package:mocktail/mocktail.dart';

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
  }
}
