import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/modules/categories/app/goal_form_page.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goal_card_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goals_tab_widget.dart';
import 'package:ithring_vest/modules/dashboard/app/dashboard_page.dart';
import 'package:ithring_vest/modules/financial_health/app/financial_health_page.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/pillar_detail_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_harness.dart';
import 'helpers/integration_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness app;

  setUpAll( () async {
    await setUpFlowEnvironment();
    registerFallbackValue(const GoalEntity(
      id: "",
      name: "",
      accountId: "",
      targetAmount: 0,
      importance: GoalImportanceEnum.medium,
      coinAcronym: "BRL",
      coinSymbol: "R\$",
      thousandSeparator: ".",
      decimalSeparator: ",",
      decimalPlaces: 2,
    ));
    registerFallbackValue(<String>[]);
  } );

  setUp( () async {
    app = AppHarness();
    await app.setUp();
    app
      ..signIn(buildUser())
      ..accounts = [buildAccount(id: "main", name: "Itau", amount: 150000, isDefault: true)];
    // The created goal is returned by the next load of the goals (the list refresh).
    when(() => app.goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds"))).thenAnswer((invocation) async {
      final goal = ( invocation.positionalArguments.first as GoalEntity ).copyWith(id: "trip");
      app.goals = [goal];
      return right(goal);
    });
  } );

  tearDown( () => app.dispose() );

  /// Dashboard -> score card -> planning pillar -> "Gerenciar objetivos" (goals tab of the planning) -> "Novo objetivo".
  Future<void> openGoalForm( WidgetTester tester ) async {
    await pumpIthringVestApp(tester);
    expect(find.byType(DashboardPage), findsOneWidget);

    await tapVisible(tester, find.text(tr("pages.financial_score.title")));
    expect(find.byType(FinancialHealthPage), findsOneWidget);
    expect(find.text(tr("pages.financial_health.pillars.title")), findsOneWidget);

    await tapVisible(tester, find.text(tr("pages.financial_health.pillar.planning.title")));
    expect(find.byType(PillarDetailSheet), findsOneWidget);

    await tapVisible(tester, find.text(tr("pages.financial_health.detail.manage_goals")));
    expect(find.byType(GoalsTabWidget), findsOneWidget);
    expect(find.text(tr("pages.goals.empty")), findsOneWidget);

    await tapVisible(tester, find.text(tr("pages.goals.btn_create")));
    expect(find.byType(GoalFormPage), findsOneWidget);
  }

  Future<void> fillAndSave( WidgetTester tester ) async {
    await tester.enterText(find.byType(TextFormField).at(0), "Trip");
    await tester.enterText(find.byType(TextFormField).at(1), "1000000");
    await tapVisible(tester, find.byType(DefaultButton));
  }

  group( 'Financial health flow', () {
    testWidgets( 'should open the financial health from the dashboard and create a goal from the planning pillar', ( tester ) async {
      // Arrange
      await openGoalForm(tester);

      // Act
      await fillAndSave(tester);

      // Assert
      final goal = verify(() => app.goalUseCase.createGoal(captureAny(), activeAccountIds: captureAny(named: "activeAccountIds"))).captured;
      expect(( goal.first as GoalEntity ).name, "Trip");
      expect(( goal.first as GoalEntity ).accountId, "main");
      expect(( goal.first as GoalEntity ).targetAmount, 1000000);
      expect(( goal.last as Iterable<String> ).toList(), ["main"]);
      expect(find.text(tr("toast.success.goal_created")), findsOneWidget);
      expect(find.byType(GoalFormPage), findsNothing);
      expect(find.byType(GoalsTabWidget), findsOneWidget);
      expect(find.byType(GoalCardWidget), findsOneWidget);
      expect(find.text("Trip"), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should keep the form and show the error when the goal cannot be created', ( tester ) async {
      // Arrange
      when(() => app.goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds")))
        .thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openGoalForm(tester);

      // Act
      await fillAndSave(tester);

      // Assert
      expect(find.text(tr("toast.error.server")), findsOneWidget);
      expect(find.byType(GoalFormPage), findsOneWidget);
      expect(app.goals, isEmpty);

      await finishFlow(tester);
    } );
  } );
}
