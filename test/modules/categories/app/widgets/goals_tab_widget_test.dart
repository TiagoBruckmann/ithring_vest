import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goal_card_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goals_tab_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/widget_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  final formPath = CategoriesPath().goalForm;

  /// R$ 2.500,00 of the R$ 10.000,00 goal (25%).
  final trip = buildGoal(id: "trip", deadline: DateTime.utc(2027, 6, 30, 12));

  /// Linked to an account that is not active anymore.
  final car = buildGoal(id: "car", name: "Car", accountId: "inactive", monthlyContribution: 0);

  /// BRL goal linked to a USD account, without quotation.
  final house = buildGoal(id: "house", name: "House", accountId: "avenue", monthlyContribution: 0);

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(env.accountUseCase.getUserAccounts).thenAnswer((_) async => right(<AccountEntity>[
      sampleAccount(id: "account", amount: 250000),
      sampleAccount(id: "avenue", name: "Avenue", amount: 100000, coin: usd),
    ]));
  } );

  tearDown( () async => env.tearDown() );

  Future<void> loadGoals( List<GoalEntity> goals ) async {
    when(env.goalUseCase.getGoals).thenAnswer((_) async => right(goals));
    await env.accountMobx.getAccounts();
    await env.goalMobx.getGoals();
  }

  /// The tab lives inside the planning page: it needs a Material ancestor.
  Widget tab( { Key? key } ) => Scaffold(body: GoalsTabWidget(key: key));

  Finder card( String id ) => find.descendant(of: find.byKey(ValueKey(id)), matching: find.byType(GoalCardWidget));

  group( 'GoalsTabWidget', () {
    testWidgets( 'should show a loading indicator while the goals are not loaded', ( tester ) async {
      // Act
      await pumpAppDeferred(tester, tab());

      // Assert
      expect(find.text("Novo objetivo"), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    } );

    testWidgets( 'should show the error and load the goals again on retry', ( tester ) async {
      // Arrange
      when(env.goalUseCase.getGoals).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await env.goalMobx.getGoals();
      await pumpApp(tester, tab());
      expect(find.text("Não foi possível carregar seus objetivos."), findsOneWidget);
      when(env.goalUseCase.getGoals).thenAnswer((_) async => right([trip]));

      // Act
      await tester.tap(find.widgetWithText(TextButton, "Tentar novamente"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Não foi possível carregar seus objetivos."), findsNothing);
      expect(find.byType(GoalCardWidget), findsOneWidget);
    } );

    testWidgets( 'should invite to create the first goal when there is none', ( tester ) async {
      // Arrange
      await loadGoals([]);
      await pumpApp(tester, tab(), routes: [formPath]);
      expect(find.text("Você ainda não tem objetivos. Cadastre um para acompanhar seu progresso."), findsOneWidget);

      // Act
      await tester.tap(find.text("Novo objetivo"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(formPath)), findsOneWidget);
    } );

    testWidgets( 'should list the goals with the progress of the linked account', ( tester ) async {
      // Arrange
      await loadGoals([trip, car, house]);

      // Act
      // Built at runtime (not const) so the constructor is covered.
      await pumpApp(tester, tab(key: UniqueKey()));

      // Assert
      expect(find.byType(GoalCardWidget), findsNWidgets(3));
      // Sorted by name: Car, House, Trip.
      expect(tester.widget<GoalCardWidget>(find.byType(GoalCardWidget).first).goal, car);
      expect(find.text("Nubank"), findsOneWidget);
      expect(find.text("R\$ 2.500,00 de R\$ 10.000,00 (25%)"), findsOneWidget);
      expect(tester.widget<GoalCardWidget>(card("trip")).progress, 2500);
      // Inactive account: no accumulated value.
      expect(find.text("Conta inativa"), findsOneWidget);
      expect(tester.widget<GoalCardWidget>(card("car")).accumulated, isNull);
      expect(tester.widget<GoalCardWidget>(card("car")).progress, 0);
      // USD account without quotation to BRL: no accumulated value either.
      expect(find.text("Avenue"), findsOneWidget);
      expect(tester.widget<GoalCardWidget>(card("house")).accumulated, isNull);
      expect(find.text("Meta: R\$ 10.000,00 · valor acumulado indisponível"), findsNWidgets(2));
    } );

    testWidgets( 'should open the edition of a goal when it is tapped', ( tester ) async {
      // Arrange
      await loadGoals([trip]);
      await pumpApp(tester, tab(), routes: [formPath]);

      // Act
      await tester.tap(find.text("Trip"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(formPath)), findsOneWidget);
    } );

    testWidgets( 'should open the creation from the "Novo objetivo" button', ( tester ) async {
      // Arrange
      await loadGoals([trip]);
      await pumpApp(tester, tab(), routes: [formPath]);

      // Act
      await tester.tap(find.text("Novo objetivo"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(formPath)), findsOneWidget);
    } );

    testWidgets( 'should show a new goal as soon as the store is reloaded', ( tester ) async {
      // Arrange: the tab is open with one goal, then a goal is created (the form reloads the store).
      await loadGoals([trip]);
      await pumpApp(tester, tab());
      expect(find.byType(GoalCardWidget), findsOneWidget);
      when(env.goalUseCase.getGoals).thenAnswer((_) async => right([trip, car]));

      // Act
      await env.goalMobx.getGoals(forceRefresh: true);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(GoalCardWidget), findsNWidgets(2));
      expect(find.text("Car"), findsOneWidget);
    } );

    testWidgets( 'should reload the goals on pull-to-refresh', ( tester ) async {
      // Arrange
      await loadGoals([trip]);
      await pumpApp(tester, tab());
      when(env.goalUseCase.getGoals).thenAnswer((_) async => right([trip, car]));

      // Act
      await tester.fling(find.byType(SingleChildScrollView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(GoalCardWidget), findsNWidgets(2));
    } );
  } );
}
