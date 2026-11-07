import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/design_system/widgets/category_card_widget.dart';
import 'package:ithring_vest/modules/categories/app/categories_page.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_harness.dart';
import 'helpers/integration_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness app;

  setUpAll(setUpFlowEnvironment);

  setUp( () async {
    app = AppHarness();
    await app.setUp();
    app.signIn(buildUser());
    when(app.categoryUseCase.getUserCategories).thenAnswer((_) async => right([
      ...userCategories(spentEssential: 50000),
      CategoryEntity("leisure", "Lazer", null, false, false, 80000, 60000, 0, 2, coinSymbol: brl.symbol, thousandSeparator: brl.thousandSeparator, decimalSeparator: brl.decimalSeparator, coinAcronym: brl.acronym),
    ]));
  } );

  tearDown( () => app.dispose() );

  Future<void> openCategories( WidgetTester tester ) async {
    await pumpIthringVestApp(tester);
    await tapVisible(tester, find.text(tr("shared.bottom_bar.categories")));
  }

  Future<void> selectFilter( WidgetTester tester, String key ) async {
    await tapVisible(tester, find.widgetWithText(ChoiceChip, tr(key)));
  }

  group( 'Categories flow', () {
    testWidgets( 'should open the categories from the bottom bar and list them with the used share', ( tester ) async {
      // Act
      await openCategories(tester);

      // Assert
      expect(find.byType(CategoriesPage), findsOneWidget);
      expect(find.byType(CategoryCardWidget), findsNWidgets(3));
      expect(find.text("${formatCoin(50000)} / ${formatCoin(200000)}"), findsOneWidget);
      expect(find.text("25%"), findsOneWidget);
      expect(find.text("${formatCoin(60000)} / ${formatCoin(80000)}"), findsOneWidget);
      expect(find.text("75%"), findsOneWidget);
      // Categories were already loaded by the dashboard: loaded once per session.
      verify(app.categoryUseCase.getUserCategories).called(1);

      await finishFlow(tester);
    } );

    testWidgets( 'should filter by kind and search by name', ( tester ) async {
      // Arrange
      await openCategories(tester);

      // Act / Assert
      await selectFilter(tester, "pages.categories.filters.essential");
      expect(find.byType(CategoryCardWidget), findsOneWidget);
      expect(find.text("Moradia"), findsOneWidget);

      await selectFilter(tester, "pages.categories.filters.revenue");
      expect(find.byType(CategoryCardWidget), findsOneWidget);
      expect(find.text("Salario"), findsOneWidget);

      await selectFilter(tester, "pages.categories.filters.all");
      await tapVisible(tester, find.byTooltip(tr("pages.categories.search")));
      await tester.enterText(find.byType(TextField), "laz");
      await tester.pumpAndSettle();
      expect(find.byType(CategoryCardWidget), findsOneWidget);
      expect(find.text("Lazer"), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should go back to the dashboard from the bottom bar', ( tester ) async {
      // Arrange
      await openCategories(tester);

      // Act
      await tapVisible(tester, find.text(tr("shared.bottom_bar.home")));

      // Assert
      expect(find.byType(CategoriesPage), findsNothing);
      expect(find.text(tr("pages.financial_score.title")), findsOneWidget);

      await finishFlow(tester);
    } );
  } );
}
