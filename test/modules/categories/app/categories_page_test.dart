import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/analysis_path.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:ithring_vest/design_system/widgets/category_card_widget.dart';
import 'package:ithring_vest/design_system/widgets/default_icon_button.dart';
import 'package:ithring_vest/modules/categories/app/categories_page.dart';
import 'package:ithring_vest/modules/categories/app/widgets/financial_balance_card_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goals_tab_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/planning_tabs_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/widget_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  void stubCategories( [List<CategoryEntity>? categories] ) {
    when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(categories ?? sampleUserCategories()));
  }

  Future<void> tapChip( WidgetTester tester, String label ) async {
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, label));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, label));
    await tester.pumpAndSettle();
  }

  group( 'CategoriesPage', () {
    testWidgets( 'should load the categories once and list them all with the categories item selected', ( tester ) async {
      // Arrange
      stubCategories();

      // Act
      // Built at runtime (not const) so the constructor is covered.
      await pumpApp(tester, CategoriesPage(key: UniqueKey()));
      await env.categoryMobx.getCategories();
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.categoryUseCase.getUserCategories()).called(1);
      expect(find.byType(CategoryCardWidget), findsNWidgets(3));
      expect(find.text("Moradia"), findsOneWidget);
      expect(find.text("R\$ 1.800,00 / R\$ 2.500,00"), findsOneWidget);
      expect(find.text("72%"), findsOneWidget);
      // The USD category keeps its own currency.
      expect(find.text("\$ 200.00 / \$ 500.00"), findsOneWidget);
      expect(tester.widget<BottomNavigationBarWidget>(find.byType(BottomNavigationBarWidget)).selectedIndex, 4);
    } );

    testWidgets( 'should filter the categories by kind', ( tester ) async {
      // Arrange
      stubCategories();
      await pumpApp(tester, const CategoriesPage());

      // Act / Assert
      await tapChip(tester, "Essenciais");
      expect(find.byType(CategoryCardWidget), findsOneWidget);
      expect(find.text("Moradia"), findsOneWidget);

      await tapChip(tester, "Não essenciais");
      expect(find.byType(CategoryCardWidget), findsOneWidget);
      expect(find.text("Viagem"), findsOneWidget);

      await tapChip(tester, "Receitas");
      expect(find.byType(CategoryCardWidget), findsOneWidget);
      expect(find.text("Salário"), findsOneWidget);

      await tapChip(tester, "Todas");
      expect(find.byType(CategoryCardWidget), findsNWidgets(3));
    } );

    testWidgets( 'should search by the translated name and clear the search when it is closed', ( tester ) async {
      // Arrange
      stubCategories();
      await pumpApp(tester, const CategoriesPage());

      // Act
      await tester.tap(find.byTooltip("Buscar categoria"));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), "mora");
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(CategoryCardWidget), findsOneWidget);
      expect(find.text("Moradia"), findsOneWidget);

      // Act
      await tester.tap(find.byTooltip("Fechar busca"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(CategoryCardWidget), findsNWidgets(3));
    } );

    testWidgets( 'should show the empty message when nothing matches', ( tester ) async {
      // Arrange
      stubCategories();
      await pumpApp(tester, const CategoriesPage());
      await tester.tap(find.byTooltip("Buscar categoria"));
      await tester.pumpAndSettle();

      // Act
      await tester.enterText(find.byType(TextField), "xyz");
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(CategoryCardWidget), findsNothing);
      expect(find.text("Nenhuma categoria encontrada."), findsOneWidget);
    } );

    testWidgets( 'should show the empty message when the user has no categories', ( tester ) async {
      // Arrange
      stubCategories([]);

      // Act
      await pumpApp(tester, const CategoriesPage());

      // Assert
      expect(find.text("Nenhuma categoria encontrada."), findsOneWidget);
    } );

    testWidgets( 'should show the loading state while the categories are loaded', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, List<CategoryEntity>>>();
      when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) => completer.future);

      // Act
      await pumpAppDeferred(tester, const CategoriesPage());

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(CategoryCardWidget), findsNothing);

      completer.complete(right(sampleUserCategories()));
      await tester.pumpAndSettle();
      expect(find.byType(CategoryCardWidget), findsNWidgets(3));
    } );

    testWidgets( 'should show the error with retry and load again when retry is tapped', ( tester ) async {
      // Arrange
      when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await pumpApp(tester, const CategoriesPage());

      // Assert
      expect(find.text("Não foi possível carregar suas categorias."), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);

      // Act
      stubCategories();
      await tester.tap(find.text("Tentar novamente"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(CategoryCardWidget), findsNWidgets(3));
      await dismissToasts(tester);
    } );

    testWidgets( 'should reload the categories when the list is pulled', ( tester ) async {
      // Arrange
      stubCategories();
      await pumpApp(tester, const CategoriesPage());

      // Act
      await tester.fling(find.byType(SingleChildScrollView).first, const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.categoryUseCase.getUserCategories()).called(2);
    } );

    testWidgets( 'should show the user budget split in the financial health card', ( tester ) async {
      // Arrange
      final user = buildUser();
      runInAction(() => env.userMobx.user = UserEntity(
        id: user.id,
        photoUrl: user.photoUrl,
        name: user.name,
        email: user.email,
        coinAcronym: user.coinAcronym,
        coinSymbol: user.coinSymbol,
        thousandSeparator: user.thousandSeparator,
        decimalSeparator: user.decimalSeparator,
        decimalPlaces: user.decimalPlaces,
        createdAt: user.createdAt,
        stepMissing: user.stepMissing,
        financialBalance: const UserFinancialBalanceEntity(60, 25.5, 14.5),
        settings: user.settings,
        oldBalance: user.oldBalance,
        isRegisterFinished: user.isRegisterFinished,
      ));
      stubCategories();

      // Act
      await pumpApp(tester, const CategoriesPage());

      // Assert
      expect(find.byType(FinancialBalanceCardWidget), findsOneWidget);
      expect(find.text("Acompanhe sua distribuição 60/25.5/14.5 e mantenha o equilíbrio."), findsOneWidget);
    } );

    testWidgets( 'should open the strategy edition when Saúde Financeira is tapped', ( tester ) async {
      // Arrange
      stubCategories();
      await pumpApp(tester, const CategoriesPage(), routes: [AnalysisPath().financialStrategy]);

      // Act
      final finder = find.text("Saúde Financeira");
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(AnalysisPath().financialStrategy)), findsOneWidget);
    } );

    testWidgets( 'should open the new category form when Nova categoria is tapped', ( tester ) async {
      // Arrange
      stubCategories();
      await pumpApp(tester, const CategoriesPage(), routes: [CategoriesPath().addCategory]);

      // Act
      await tester.ensureVisible(find.byType(DefaultIconButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DefaultIconButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(CategoriesPath().addCategory)), findsOneWidget);
    } );

    testWidgets( 'should open the category edition when a category is tapped', ( tester ) async {
      // Arrange
      stubCategories();
      await pumpApp(tester, const CategoriesPage(), routes: [CategoriesPath().addCategory]);

      // Act
      await tester.ensureVisible(find.text("Moradia"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Moradia"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(CategoriesPath().addCategory)), findsOneWidget);
    } );

    testWidgets( 'should ask to close the app when the back button is pressed', ( tester ) async {
      // Arrange
      stubCategories();
      await pumpApp(tester, const CategoriesPage(), routes: [CategoriesPath().addCategory]);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(CategoriesPage), findsOneWidget);
    } );

    testWidgets( 'should show the planning title and the two tabs, opening on the categories', ( tester ) async {
      // Arrange
      stubCategories();

      // Act
      await pumpApp(tester, const CategoriesPage());

      // Assert
      expect(find.text("Planejamento"), findsWidgets);
      expect(find.byType(PlanningTabsWidget), findsOneWidget);
      expect(tester.widget<PlanningTabsWidget>(find.byType(PlanningTabsWidget)).selected, CategoriesPage.categoriesTabIndex);
      expect(find.byType(GoalsTabWidget), findsNothing);
      expect(find.byTooltip("Buscar categoria"), findsOneWidget);
    } );

    testWidgets( 'should open on the goals tab without the search', ( tester ) async {
      // Arrange
      stubCategories();
      await env.goalMobx.getGoals();

      // Act
      await pumpApp(tester, const CategoriesPage(initialTab: CategoriesPage.goalsTabIndex));

      // Assert
      expect(find.byType(GoalsTabWidget), findsOneWidget);
      expect(find.byType(CategoryCardWidget), findsNothing);
      expect(find.byTooltip("Buscar categoria"), findsNothing);
    } );

    testWidgets( 'should keep an invalid initial tab inside the available tabs', ( tester ) async {
      // Arrange
      stubCategories();
      await env.goalMobx.getGoals();

      // Act
      await pumpApp(tester, const CategoriesPage(initialTab: 7));

      // Assert
      expect(tester.widget<PlanningTabsWidget>(find.byType(PlanningTabsWidget)).selected, CategoriesPage.goalsTabIndex);
    } );

    testWidgets( 'should switch between the tabs and close the search when leaving the categories', ( tester ) async {
      // Arrange
      stubCategories();
      await env.goalMobx.getGoals();
      await pumpApp(tester, const CategoriesPage());
      await tester.tap(find.byTooltip("Buscar categoria"));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), "mora");
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.bySemanticsLabel("Objetivos"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(GoalsTabWidget), findsOneWidget);
      expect(find.byTooltip("Fechar busca"), findsNothing);

      // Act
      await tester.tap(find.bySemanticsLabel("Categorias"));
      await tester.pumpAndSettle();

      // Assert: back on the categories, the search was closed and cleared.
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(CategoryCardWidget), findsNWidgets(3));
    } );

    testWidgets( 'should keep the categories tab when it is selected again', ( tester ) async {
      // Arrange
      stubCategories();
      await pumpApp(tester, const CategoriesPage());
      await tester.tap(find.byTooltip("Buscar categoria"));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.bySemanticsLabel("Categorias"));
      await tester.pumpAndSettle();

      // Assert: the search stays open on the categories tab.
      expect(find.byType(TextField), findsOneWidget);
    } );
  } );
}
