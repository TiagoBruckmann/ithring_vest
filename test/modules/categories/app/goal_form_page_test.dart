import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/modules/categories/app/goal_form_page.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goal_form_widget.dart';
import 'package:ithring_vest/modules/categories/routes/categories_route.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  final goal = buildGoal(deadline: DateTime.utc(2027, 6, 30, 12));

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    registerFallbackValue(<String>[]);
    when(env.accountUseCase.getUserAccounts).thenAnswer((_) async => right(<AccountEntity>[sampleAccount(id: "account")]));
    when(() => env.goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds"))).thenAnswer((invocation) async {
      return right(( invocation.positionalArguments.first as GoalEntity ).copyWith(id: "new"));
    });
    when(() => env.goalUseCase.updateGoal(any())).thenAnswer((_) async => right(null));
    when(() => env.goalUseCase.deleteGoal(any())).thenAnswer((_) async => right(null));
  } );

  tearDown( () async => env.tearDown() );

  /// Opens the page over a home route, as the goals list does, so the save can pop it.
  Future<void> openPage( WidgetTester tester, { GoalEntity? edit } ) async {
    await env.accountMobx.getAccounts();
    await pumpRouterApp(
      tester,
      initialLocation: "/",
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        ...CategoriesRoute.getInstance().routes,
      ],
    );
    unawaited(Session.navigation.push(CategoriesPath().goalForm, object: edit));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible( WidgetTester tester, Finder finder ) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> fillAndSave( WidgetTester tester ) async {
    await tester.enterText(find.byType(TextFormField).at(0), "Trip");
    await tester.enterText(find.byType(TextFormField).at(1), "1000000");
    await tapVisible(tester, find.byType(DefaultButton));
  }

  Future<void> confirmDelete( WidgetTester tester, { bool confirm = true } ) async {
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text("Deseja realmente excluir este objetivo? Essa ação não pode ser desfeita."), findsOneWidget);
    await tester.tap(confirm ? find.byType(TextButton).last : find.byType(TextButton).first);
    await tester.pumpAndSettle();
  }

  group( 'GoalFormPage (new goal)', () {
    testWidgets( 'should open the empty form without the delete action', ( tester ) async {
      // Act
      await openPage(tester);

      // Assert
      expect(find.byType(GoalFormPage), findsOneWidget);
      expect(find.text("Novo objetivo"), findsOneWidget);
      expect(find.byType(GoalFormWidget), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    } );

    testWidgets( 'should create the goal, show the success, refresh the goals and go back', ( tester ) async {
      // Arrange
      await openPage(tester);
      clearInteractions(env.goalUseCase);

      // Act
      await fillAndSave(tester);

      // Assert
      verify(() => env.goalUseCase.createGoal(any(), activeAccountIds: ["account"])).called(1);
      expect(find.text("Objetivo criado com sucesso!"), findsOneWidget);
      expect(find.byType(GoalFormPage), findsNothing);
      expect(find.text("home"), findsOneWidget);
      verify(env.goalUseCase.getGoals).called(1);
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the page and show the error when the creation fails', ( tester ) async {
      // Arrange
      when(() => env.goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds")))
        .thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openPage(tester);

      // Act
      await fillAndSave(tester);

      // Assert
      expect(find.text("Não foi possível efetuar essa operação. Tente novamente mais tarde."), findsOneWidget);
      expect(find.byType(GoalFormPage), findsOneWidget);
      expect(find.byType(GoalFormWidget), findsOneWidget);
      await dismissToasts(tester);
    } );
  } );

  group( 'GoalFormPage (edition)', () {
    testWidgets( 'should open the goal with the delete action', ( tester ) async {
      // Act
      await openPage(tester, edit: goal);

      // Assert
      expect(find.text("Editar objetivo"), findsOneWidget);
      expect(find.text("Trip"), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
      expect(find.text("Salvar alterações"), findsOneWidget);
    } );

    testWidgets( 'should update the goal and go back', ( tester ) async {
      // Arrange
      await openPage(tester, edit: goal);

      // Act
      await tapVisible(tester, find.byType(DefaultButton));

      // Assert
      verify(() => env.goalUseCase.updateGoal(any())).called(1);
      expect(find.text("Objetivo atualizado com sucesso!"), findsOneWidget);
      expect(find.text("home"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should delete the goal and go back when the deletion is confirmed', ( tester ) async {
      // Arrange
      await openPage(tester, edit: goal);

      // Act
      await confirmDelete(tester);

      // Assert
      verify(() => env.goalUseCase.deleteGoal(goal)).called(1);
      expect(find.text("Objetivo excluído com sucesso!"), findsOneWidget);
      expect(find.byType(GoalFormPage), findsNothing);
      await dismissToasts(tester);
    } );

    testWidgets( 'should not delete when the deletion dialog is cancelled', ( tester ) async {
      // Arrange
      await openPage(tester, edit: goal);

      // Act
      await confirmDelete(tester, confirm: false);

      // Assert
      verifyNever(() => env.goalUseCase.deleteGoal(any()));
      expect(find.byType(GoalFormPage), findsOneWidget);
    } );
  } );
}
