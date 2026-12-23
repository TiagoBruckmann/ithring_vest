import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/modules/categories/app/create_upd_category_page.dart';
import 'package:ithring_vest/modules/categories/app/widgets/category_form_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/category_icon_picker_widget.dart';
import 'package:ithring_vest/modules/categories/routes/categories_route.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  /// "Moradia": essential, BRL, R$ 1.800,00 spent of R$ 2.500,00.
  final house = sampleUserCategories()[1];

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    registerFallbackValue(house);
    when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(sampleUserCategories()));
    when(() => env.categoryUseCase.createUserCategory(any(), takenNames: any(named: "takenNames"))).thenAnswer((invocation) async => right(invocation.positionalArguments.first as CategoryEntity));
    when(() => env.categoryUseCase.updateUserCategory(any())).thenAnswer((_) async => right(null));
    when(() => env.categoryUseCase.deleteUserCategory(any())).thenAnswer((_) async => right(null));
  } );

  tearDown( () async => env.tearDown() );

  /// Opens the page over a home route, as the categories list does, so the save can pop it.
  Future<void> openPage( WidgetTester tester, { CategoryEntity? category } ) async {
    await env.categoryMobx.getCategories();
    await pumpRouterApp(
      tester,
      initialLocation: "/",
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        ...CategoriesRoute.getInstance().routes,
      ],
    );
    unawaited(Session.navigation.push(CategoriesPath().addCategory, object: category));
    await tester.pumpAndSettle();
  }

  Finder nameField() => find.byType(TextFormField).at(0);

  Finder limitField() => find.byType(TextFormField).at(1);

  Future<void> tapVisible( WidgetTester tester, Finder finder ) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> confirmDelete( WidgetTester tester, { bool confirm = true } ) async {
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(confirm ? find.byType(TextButton).last : find.byType(TextButton).first);
    await tester.pumpAndSettle();
  }

  group( 'CreateUpdCategoryPage (new category)', () {
    testWidgets( 'should show an empty form with the user currency, the types and the default icons', ( tester ) async {
      // Act
      await openPage(tester);

      // Assert
      expect(find.text("Nova categoria"), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(tester.widget<TextFormField>(nameField()).enabled, isTrue);
      expect(find.text("BRL - Real Brasileiro"), findsOneWidget);
      expect(find.text("R\$ 0,00"), findsOneWidget);
      for ( final type in ["Receita", "Essencial", "Não essencial"] ) {
        expect(find.widgetWithText(ChoiceChip, type), findsOneWidget);
      }
      expect(find.descendant(of: find.byType(CategoryIconPickerWidget), matching: find.byType(InkWell)), findsNWidgets(3));
      verify(() => env.coinUseCase.getCoins()).called(1);
      verify(() => env.categoryUseCase.getDefaultCategories()).called(1);
    } );

    testWidgets( 'should create the category with the form values, reload the list and close the page', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tester.enterText(nameField(), "  Mercado ");
      await tapVisible(tester, find.widgetWithText(ChoiceChip, "Não essencial"));
      await tester.enterText(limitField(), "15000");
      await tapVisible(tester, find.descendant(of: find.byType(CategoryIconPickerWidget), matching: find.byType(InkWell)).at(1));
      await tapVisible(tester, find.text("Criar categoria"));

      // Assert
      final captured = verify(() => env.categoryUseCase.createUserCategory(captureAny(), takenNames: captureAny(named: "takenNames"))).captured;
      final category = captured.first as CategoryEntity;
      expect(category.name, "Mercado");
      expect(category.valueLimit, 15000);
      expect(category.coinAcronym, "BRL");
      expect(category.isRevenue, isFalse);
      expect(category.isEssentialExpense, isFalse);
      expect(category.icon, materialIcon(Icons.home));
      expect(captured.last, ["Salário", "Moradia", "Viagem"]);
      expect(find.byType(CreateUpdCategoryPage), findsNothing);
      expect(find.text("home"), findsOneWidget);
      // Loaded when the page opened and again after the save.
      verify(() => env.categoryUseCase.getUserCategories()).called(2);
      await dismissToasts(tester);
    } );

    testWidgets( 'should create a revenue in another currency', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tester.enterText(nameField(), "Freelas");
      await tapVisible(tester, find.widgetWithText(ChoiceChip, "Receita"));
      await tapVisible(tester, find.text("BRL - Real Brasileiro"));
      await tapVisible(tester, find.text("USD - Dólar Americano").last);
      await tester.enterText(limitField(), "100050");
      await tapVisible(tester, find.text("Criar categoria"));

      // Assert
      final category = verify(() => env.categoryUseCase.createUserCategory(captureAny(), takenNames: any(named: "takenNames"))).captured.single as CategoryEntity;
      expect(category.isRevenue, isTrue);
      expect(category.coinAcronym, "USD");
      expect(category.coinSymbol, "\$");
      expect(category.valueLimit, 100050);
      await dismissToasts(tester);
    } );

    testWidgets( 'should show the validations and not save an empty form', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tapVisible(tester, find.text("Criar categoria"));

      // Assert
      expect(find.text("O nome da categoria deve ter entre 3 e 50 caracteres."), findsOneWidget);
      expect(find.text("O valor do limite da categoria deve ser maior que 0."), findsOneWidget);
      expect(find.text("Campos inválidos, verifique as validações em vermelho e tente novamente."), findsOneWidget);
      verifyNever(() => env.categoryUseCase.createUserCategory(any(), takenNames: any(named: "takenNames")));
      await dismissToasts(tester);
    } );

    testWidgets( 'should not accept the name of a category already shown in the month', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tester.enterText(nameField(), "moradia");
      await tester.enterText(limitField(), "1000");
      await tapVisible(tester, find.text("Criar categoria"));

      // Assert
      expect(find.text("Já existe uma categoria com esse nome neste mês."), findsOneWidget);
      verifyNever(() => env.categoryUseCase.createUserCategory(any(), takenNames: any(named: "takenNames")));
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the form and show the reason when the creation fails', ( tester ) async {
      // Arrange
      when(() => env.categoryUseCase.createUserCategory(any(), takenNames: any(named: "takenNames"))).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openPage(tester);

      // Act
      await tester.enterText(nameField(), "Mercado");
      await tester.enterText(limitField(), "1000");
      await tapVisible(tester, find.text("Criar categoria"));

      // Assert
      expect(find.byType(CreateUpdCategoryPage), findsOneWidget);
      expect(find.text("Não foi possível efetuar essa operação. Tente novamente mais tarde."), findsOneWidget);
      expect(tester.widget<TextFormField>(nameField()).controller?.text, "Mercado");
      await dismissToasts(tester);
    } );

    testWidgets( 'should show the loading until the form data is loaded', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, List<CoinEntity>>>();
      when(() => env.coinUseCase.getCoins()).thenAnswer((_) => completer.future);

      // Act
      await env.categoryMobx.getCategories();
      await pumpRouterApp(
        tester,
        initialLocation: "/",
        routes: [
          GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
          ...CategoriesRoute.getInstance().routes,
        ],
      );
      unawaited(Session.navigation.push(CategoriesPath().addCategory));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Assert
      expect(find.byType(CategoryFormWidget), findsNothing);

      // Act
      completer.complete(right(sampleCoins));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(CategoryFormWidget), findsOneWidget);
    } );
  } );

  group( 'CreateUpdCategoryPage (edition)', () {
    testWidgets( 'should show the category with only the monthly limit editable', ( tester ) async {
      // Act
      await openPage(tester, category: house);

      // Assert
      expect(find.text("Editar categoria"), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
      expect(find.text("Nome, tipo, moeda e ícone ficam fixos depois da criação. Você pode alterar o limite mensal."), findsOneWidget);
      final name = tester.widget<TextFormField>(nameField());
      expect(name.enabled, isFalse);
      expect(name.controller?.text, "Moradia");
      expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, "Essencial")).selected, isTrue);
      expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, "Receita")).onSelected, isNull);
      expect(tester.widget<PopupMenuButton<CoinEntity>>(find.byType(PopupMenuButton<CoinEntity>)).enabled, isFalse);
      expect(find.text("R\$ 2.500,00"), findsOneWidget);
      expect(find.byType(CategoryIconPickerWidget), findsNothing);
      verifyNever(() => env.coinUseCase.getCoins());
    } );

    testWidgets( 'should save the new monthly limit and close the page', ( tester ) async {
      // Arrange
      await openPage(tester, category: house);

      // Act
      await tester.enterText(limitField(), "300000");
      await tapVisible(tester, find.text("Salvar alterações"));

      // Assert
      final category = verify(() => env.categoryUseCase.updateUserCategory(captureAny())).captured.single as CategoryEntity;
      expect(category, house.copyWith(valueLimit: 300000));
      expect(find.text("home"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should delete the category and close the page when the deletion is confirmed', ( tester ) async {
      // Arrange
      await openPage(tester, category: house);

      // Act
      await confirmDelete(tester);

      // Assert
      verify(() => env.categoryUseCase.deleteUserCategory(house)).called(1);
      expect(find.byType(CreateUpdCategoryPage), findsNothing);
      expect(find.text("home"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the page and show the reason when the category has expenses', ( tester ) async {
      // Arrange
      when(() => env.categoryUseCase.deleteUserCategory(any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.category_with_expense")));
      await openPage(tester, category: house);

      // Act
      await confirmDelete(tester);

      // Assert
      expect(find.byType(CreateUpdCategoryPage), findsOneWidget);
      expect(find.text("Não é possível excluir uma categoria com gasto no mês."), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should not delete when the deletion dialog is cancelled', ( tester ) async {
      // Arrange
      await openPage(tester, category: house);

      // Act
      await confirmDelete(tester, confirm: false);

      // Assert
      verifyNever(() => env.categoryUseCase.deleteUserCategory(any()));
      expect(find.byType(CreateUpdCategoryPage), findsOneWidget);
    } );
  } );
}
