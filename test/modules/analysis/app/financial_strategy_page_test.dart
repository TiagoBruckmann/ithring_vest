import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/analysis_path.dart';
import 'package:ithring_vest/modules/analysis/app/financial_strategy_page.dart';
import 'package:ithring_vest/modules/analysis/routes/analysis_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/domain_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUpAll( () {
    registerFallbackValue(UserFinancialBalanceEntity.default503020());
  } );

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    runInAction(() => env.userMobx.user = buildUser());
    when(() => env.userUseCase.updateFinancialBalance(any(), any())).thenAnswer((invocation) async {
      final user = invocation.positionalArguments.first as UserEntity;
      return right(user.copyWith(financialBalance: invocation.positionalArguments.last as UserFinancialBalanceEntity));
    });
  } );

  tearDown( () async => env.tearDown() );

  /// Opens the page over a "home" route, as the analysis and the categories open it.
  Future<void> openPage( WidgetTester tester ) async {
    final router = await pumpRouterApp(
      tester,
      initialLocation: "/",
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        ...AnalysisRoute.getInstance().routes,
      ],
    );
    unawaited(router.push(AnalysisPath().financialStrategy));
    await tester.pumpAndSettle();
  }

  /// Moves the slider [index] (0 essential, 1 non-essential, 2 investments) to [value].
  Future<void> slide( WidgetTester tester, int index, double value ) async {
    tester.widget<Slider>(find.byType(Slider).at(index)).onChanged?.call(value);
    await tester.pumpAndSettle();
  }

  TextButton saveButton( WidgetTester tester ) => tester.widget<TextButton>(find.widgetWithText(TextButton, "Salvar"));

  group( 'FinancialStrategyPage', () {
    testWidgets( 'should open with the strategy of the user, the recommended model and the tip', ( tester ) async {
      // Act
      await openPage(tester);

      // Assert
      expect(find.byType(FinancialStrategyPage), findsOneWidget);
      expect(find.text("Editar estratégia"), findsOneWidget);
      expect(find.text("Sua estratégia financeira"), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(find.text("50%"), findsWidgets);
      expect(find.text("100%"), findsWidgets);
      expect(find.text("A soma dos grupos precisa ser 100% para salvar."), findsNothing);
      expect(saveButton(tester).onPressed, isNotNull);
      await tester.scrollUntilVisible(find.textContaining("Dica:"), 200);
      expect(find.textContaining("Dica:"), findsOneWidget);
    } );

    testWidgets( 'should show only the percentages in the preview without revenue in the month', ( tester ) async {
      // Act
      await openPage(tester);
      await tester.scrollUntilVisible(find.text("Prévia da sua estratégia"), 200);

      // Assert
      expect(find.text("Lance as receitas do mês para ver o valor de cada grupo."), findsOneWidget);
      expect(find.textContaining("R\$"), findsNothing);
    } );

    testWidgets( 'should show the value of each group from the revenue of the month', ( tester ) async {
      // Arrange
      when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right([
        buildCategory(isRevenue: true, valueLimit: 350000, valueSpent: 350000),
      ]));
      await tester.runAsync(() => env.categoryMobx.getCategories());

      // Act
      await openPage(tester);
      await tester.scrollUntilVisible(find.text("R\$ 1.750,00"), 200);

      // Assert
      expect(find.text("R\$ 1.750,00"), findsOneWidget);
      expect(find.text("R\$ 1.050,00"), findsOneWidget);
      expect(find.text("R\$ 700,00"), findsOneWidget);
      expect(find.text("Lance as receitas do mês para ver o valor de cada grupo."), findsNothing);
    } );

    testWidgets( 'should block the save while the groups do not add up to 100%', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await slide(tester, 0, 60);

      // Assert
      expect(find.text("110%"), findsWidgets);
      expect(find.text("A soma dos grupos precisa ser 100% para salvar."), findsOneWidget);
      expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
    } );

    testWidgets( 'should apply the recommended model', ( tester ) async {
      // Arrange
      await openPage(tester);
      await slide(tester, 1, 10);

      // Act
      await tester.tap(find.text("Usar modelo recomendado (50/30/20)"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(saveButton(tester).onPressed, isNotNull);
    } );

    testWidgets( 'should save the strategy, show the success and go back', ( tester ) async {
      // Arrange
      await openPage(tester);
      await slide(tester, 0, 60);
      await slide(tester, 1, 20);

      // Act
      await tester.tap(find.text("Salvar"));
      await tester.pumpAndSettle();

      // Assert
      final balance = verify(() => env.userUseCase.updateFinancialBalance(any(), captureAny())).captured.single as UserFinancialBalanceEntity;
      expect([balance.essentialExpenses, balance.nonEssentialExpenses, balance.investments], [60, 20, 20]);
      verify(() => env.cubitUserMobx.setUser(any())).called(1);
      expect(find.text("Estratégia atualizada com sucesso!"), findsOneWidget);
      expect(find.text("home"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should show the failure and keep the form when saving fails', ( tester ) async {
      // Arrange
      when(() => env.userUseCase.updateFinancialBalance(any(), any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openPage(tester);

      // Act
      await tester.tap(find.text("Salvar"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(FinancialStrategyPage), findsOneWidget);
      expect(saveButton(tester).onPressed, isNotNull);
      verifyNever(() => env.cubitUserMobx.setUser(any()));
      await dismissToasts(tester);
    } );

    testWidgets( 'should disable the form while saving', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, UserEntity>>();
      when(() => env.userUseCase.updateFinancialBalance(any(), any())).thenAnswer((_) => completer.future);
      await openPage(tester);

      // Act
      await tester.tap(find.text("Salvar"));
      await tester.pump();

      // Assert
      expect(saveButton(tester).onPressed, isNull);
      expect(tester.widget<Slider>(find.byType(Slider).first).onChanged, isNull);
      completer.complete(left(ServerFailure("toast.error.server")));
      await tester.pumpAndSettle();
      await dismissToasts(tester);
    } );
  } );
}
