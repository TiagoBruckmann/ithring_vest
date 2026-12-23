import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/design_system/widgets/category_card_widget.dart';
import 'package:ithring_vest/modules/categories/app/categories_page.dart';
import 'package:ithring_vest/modules/categories/app/create_upd_category_page.dart';
import 'package:material_ui/material_ui.dart';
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
    await tapVisible(tester, find.text(tr("shared.bottom_bar.planning")));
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

    testWidgets( 'should create a category in a single page and show it in the list', ( tester ) async {
      // Arrange
      final saved = <CategoryEntity>[...userCategories(spentEssential: 50000)];
      when(app.categoryUseCase.getUserCategories).thenAnswer((_) async => right(List.of(saved)));
      when(() => app.categoryUseCase.createUserCategory(any(), takenNames: any(named: "takenNames"))).thenAnswer((invocation) async {
        final category = invocation.positionalArguments.first as CategoryEntity;
        saved.add(category);
        return right(category);
      });
      await openCategories(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.categories.new_category")));
      await tester.enterText(find.byType(TextFormField).at(0), "Mercado");
      await tapVisible(tester, find.widgetWithText(ChoiceChip, tr("pages.categories.form.types.nonEssential")));
      await tester.enterText(find.byType(TextFormField).at(1), "45000");
      await tapVisible(tester, find.text(tr("pages.categories.form.btn_create")));

      // Assert
      expect(find.byType(CreateUpdCategoryPage), findsNothing);
      expect(find.byType(CategoriesPage), findsOneWidget);
      expect(find.text("Mercado"), findsOneWidget);
      expect(find.text("${formatCoin(0)} / ${formatCoin(45000)}"), findsOneWidget);
      final created = verify(() => app.categoryUseCase.createUserCategory(captureAny(), takenNames: captureAny(named: "takenNames"))).captured;
      expect(( created.first as CategoryEntity ).isEssentialExpense, isFalse);
      expect(created.last, ["Salario", "Moradia"]);

      await finishFlow(tester);
    } );

    testWidgets( 'should block a repeated name when creating a category', ( tester ) async {
      // Arrange
      await openCategories(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.categories.new_category")));
      await tester.enterText(find.byType(TextFormField).at(0), "lazer");
      await tester.enterText(find.byType(TextFormField).at(1), "1000");
      await tapVisible(tester, find.text(tr("pages.categories.form.btn_create")));

      // Assert
      expect(find.text(tr("validations.invalid.category_name_taken")), findsOneWidget);
      verifyNever(() => app.categoryUseCase.createUserCategory(any(), takenNames: any(named: "takenNames")));

      await finishFlow(tester);
    } );

    testWidgets( 'should edit the monthly limit of a category from the list', ( tester ) async {
      // Arrange
      when(() => app.categoryUseCase.updateUserCategory(any())).thenAnswer((_) async => right(null));
      await openCategories(tester);

      // Act
      await tapVisible(tester, find.text("Lazer"));
      expect(tester.widget<TextFormField>(find.byType(TextFormField).at(0)).enabled, isFalse);
      await tester.enterText(find.byType(TextFormField).at(1), "90000");
      await tapVisible(tester, find.text(tr("pages.categories.form.btn_update")));

      // Assert
      final updated = verify(() => app.categoryUseCase.updateUserCategory(captureAny())).captured.single as CategoryEntity;
      expect(updated.id, "leisure");
      expect(updated.valueLimit, 90000);
      expect(updated.valueSpent, 60000);
      expect(find.byType(CategoriesPage), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should not delete a category with expenses and explain why', ( tester ) async {
      // Arrange
      when(() => app.categoryUseCase.deleteUserCategory(any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.category_with_expense")));
      await openCategories(tester);

      // Act
      await tapVisible(tester, find.text("Lazer"));
      await tapVisible(tester, find.byIcon(Icons.delete_outline));
      await tapVisible(tester, find.text(tr("shared.btn_confirm")));

      // Assert
      expect(find.byType(CreateUpdCategoryPage), findsOneWidget);
      expect(find.text(tr("toast.error.category_with_expense")), findsOneWidget);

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
