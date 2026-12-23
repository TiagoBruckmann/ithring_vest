import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/modules/categories/app/cubit/goal_form_cubit.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goal_form_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goal_importance_chips_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/mocks.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/widget_test_helpers.dart';

void main() {
  late MockGoalUseCase goalUseCase;

  final today = DateTime(2026, 11, 15, 10, 30);
  final brlAccount = sampleAccount(id: "account");
  final usdAccount = sampleAccount(id: "avenue", name: "Avenue", coin: usd);

  const invalidFields = "Campos inválidos, verifique as validações em vermelho e tente novamente.";
  const nameError = "O nome do objetivo deve ter entre 3 e 50 caracteres.";
  const aboveMax = "O valor excede o máximo permitido (999.999.999.999,99).";

  setUpAll( () {
    registerFallbackValue(buildGoal());
    registerFallbackValue(<String>[]);
  } );

  setUp( () {
    Session.user = buildUser();
    goalUseCase = MockGoalUseCase();
    when(() => goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds"))).thenAnswer((_) async => right(buildGoal()));
  } );

  tearDown( () {
    Session.user = UserEntity.empty();
  } );

  /// Pumps the form of a cubit loaded with [accounts] (and [goal] in the edition), rebuilt on every
  /// form state, as the goal form page does.
  Future<GoalFormCubit> pumpForm( WidgetTester tester, { List<AccountEntity>? accounts, GoalEntity? goal } ) async {
    final cubit = GoalFormCubit(goalUseCase)..load(accounts: accounts ?? [brlAccount, usdAccount], goal: goal);
    addTearDown(cubit.close);
    await pumpApp(tester, Scaffold(
      body: BlocBuilder<GoalFormCubit, GoalFormState>(
        bloc: cubit,
        buildWhen: ( previous, next ) => next is GoalFormReadyState,
        builder: ( context, state ) => GoalFormWidget(key: const ValueKey("form"), cubit: cubit, state: state as GoalFormReadyState, today: today),
      ),
    ));
    return cubit;
  }

  GoalFormReadyState ready( GoalFormCubit cubit ) => cubit.state as GoalFormReadyState;

  Finder nameField() => find.byType(TextFormField).at(0);

  Finder targetField() => find.byType(TextFormField).at(1);

  Finder contributionField() => find.byType(TextFormField).at(2);

  Future<void> tapVisible( WidgetTester tester, Finder finder ) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> submit( WidgetTester tester ) => tapVisible(tester, find.byType(DefaultButton));

  group( 'GoalFormWidget', () {
    testWidgets( 'should show the empty form of a new goal', ( tester ) async {
      // Act
      await pumpForm(tester);

      // Assert
      expect(find.text("Nome"), findsOneWidget);
      expect(find.text("Ex.: Viagem, carro, aposentadoria"), findsOneWidget);
      expect(find.text("Conta do objetivo"), findsOneWidget);
      expect(find.text("Nubank (BRL)"), findsOneWidget);
      expect(find.text("Valor-alvo"), findsOneWidget);
      expect(find.text("Aporte mensal planejado (opcional)"), findsOneWidget);
      expect(find.text("Sem prazo"), findsOneWidget);
      expect(find.byTooltip("Remover prazo"), findsNothing);
      expect(find.byType(GoalImportanceChipsWidget), findsOneWidget);
      expect(find.text("Criar objetivo"), findsOneWidget);
    } );

    testWidgets( 'should block the save and show the validations of an empty form', ( tester ) async {
      // Arrange
      await pumpForm(tester);

      // Act
      await submit(tester);

      // Assert
      expect(find.text(nameError), findsOneWidget);
      expect(find.text(invalidFields), findsOneWidget);
      verifyNever(() => goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds")));
      await settleToasts(tester);
    } );

    testWidgets( 'should show the goal message when the target is zero', ( tester ) async {
      // Arrange
      await pumpForm(tester);
      await tester.enterText(nameField(), "Trip");

      // Act
      await submit(tester);

      // Assert
      expect(find.text("Informe um valor-alvo maior que zero."), findsOneWidget);
      await settleToasts(tester);
    } );

    testWidgets( 'should not save a goal with a zero target', ( tester ) async {
      // Arrange
      await pumpForm(tester);
      await tester.enterText(nameField(), "Trip");

      // Act
      await submit(tester);

      // Assert
      expect(find.text(nameError), findsNothing);
      expect(find.text(invalidFields), findsOneWidget);
      verifyNever(() => goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds")));
      await settleToasts(tester);
    } );

    testWidgets( 'should reject a target and a contribution above the maximum amount', ( tester ) async {
      // Arrange
      // The masked field never holds more than 12 integer digits (flutter_masked_text2 ignores them),
      // so the validators are called with the value directly.
      await pumpForm(tester);
      const above = "R\$ 1.000.000.000.000,00";
      const valid = "R\$ 1.000,00";

      // Act
      final target = tester.widget<TextFormField>(targetField()).validator;
      final contribution = tester.widget<TextFormField>(contributionField()).validator;

      // Assert
      expect(target?.call(above), aboveMax);
      expect(contribution?.call(above), aboveMax);
      expect(target?.call(valid), isNull);
      expect(contribution?.call(valid), isNull);
      expect(contribution?.call(null), isNull);
    } );

    testWidgets( 'should save a valid goal', ( tester ) async {
      // Arrange
      await pumpForm(tester);
      await tester.enterText(nameField(), "Trip");
      await tester.enterText(targetField(), "1000000");
      await tester.enterText(contributionField(), "50000");

      // Act
      await submit(tester);

      // Assert
      final goal = verify(() => goalUseCase.createGoal(captureAny(), activeAccountIds: any(named: "activeAccountIds"))).captured.single as GoalEntity;
      expect(goal.name, "Trip");
      expect(goal.targetAmount, 1000000);
      expect(goal.monthlyContribution, 50000);
      expect(goal.accountId, "account");
    } );

    testWidgets( 'should change the account and the mask of the values', ( tester ) async {
      // Arrange
      final cubit = await pumpForm(tester);

      // Act
      await tapVisible(tester, find.text("Nubank (BRL)"));
      await tapVisible(tester, find.text("Avenue (USD)").last);

      // Assert
      expect(ready(cubit).account, usdAccount);
      expect(ready(cubit).targetController.text, "\$ 0.00");
    } );

    testWidgets( 'should pick the deadline in the calendar and remove it', ( tester ) async {
      // Arrange
      final cubit = await pumpForm(tester);

      // Act
      await tapVisible(tester, find.text("Sem prazo"));
      await tester.tap(find.text("20"));
      await tester.tap(find.text("OK"));
      await tester.pumpAndSettle();

      // Assert
      expect(ready(cubit).deadline, DateTime(2026, 11, 20));
      expect(find.text("Sem prazo"), findsNothing);

      // Act: the calendar opens again on the chosen day, and the deadline is removed.
      await tapVisible(tester, find.byIcon(Icons.event_outlined));
      await tester.tap(find.descendant(of: find.byType(DatePickerDialog), matching: find.byType(TextButton)).first);
      await tester.pumpAndSettle();
      expect(ready(cubit).deadline, DateTime(2026, 11, 20));
      await tapVisible(tester, find.byTooltip("Remover prazo"));

      // Assert
      expect(ready(cubit).deadline, isNull);
      expect(find.text("Sem prazo"), findsOneWidget);
    } );

    testWidgets( 'should keep the deadline when the calendar is cancelled', ( tester ) async {
      // Arrange
      final cubit = await pumpForm(tester);

      // Act
      await tapVisible(tester, find.text("Sem prazo"));
      await tester.tap(find.descendant(of: find.byType(DatePickerDialog), matching: find.byType(TextButton)).first);
      await tester.pumpAndSettle();

      // Assert
      expect(ready(cubit).deadline, isNull);
    } );

    testWidgets( 'should change the importance', ( tester ) async {
      // Arrange
      final cubit = await pumpForm(tester);

      // Act
      await tapVisible(tester, find.text("Baixa"));

      // Assert
      expect(ready(cubit).importance, GoalImportanceEnum.low);
    } );

    testWidgets( 'should ask for an active account and block the save without one', ( tester ) async {
      // Arrange
      await pumpForm(tester, accounts: const []);
      await tester.enterText(nameField(), "Trip");
      await tester.enterText(targetField(), "1000000");

      // Act
      await submit(tester);

      // Assert
      expect(find.text("Cadastre uma conta ativa para criar um objetivo."), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<AccountEntity>), findsNothing);
      expect(find.text(invalidFields), findsOneWidget);
      verifyNever(() => goalUseCase.createGoal(any(), activeAccountIds: any(named: "activeAccountIds")));
      await settleToasts(tester);
    } );

    testWidgets( 'should keep the account fixed in the edition', ( tester ) async {
      // Act
      await pumpForm(tester, goal: buildGoal(deadline: DateTime.utc(2027, 6, 30, 12)));

      // Assert
      final dropdown = tester.widget<DropdownButton<AccountEntity>>(find.byType(DropdownButton<AccountEntity>));
      expect(dropdown.onChanged, isNull);
      expect(find.text("Salvar alterações"), findsOneWidget);
      expect(find.byTooltip("Remover prazo"), findsOneWidget);
    } );

    testWidgets( 'should disable the fields while saving', ( tester ) async {
      // Arrange
      final cubit = GoalFormCubit(goalUseCase)..load(accounts: [brlAccount], goal: buildGoal(deadline: DateTime.utc(2027, 6, 30, 12)));
      addTearDown(cubit.close);

      // Act
      await pumpApp(tester, Scaffold(body: GoalFormWidget(cubit: cubit, state: ready(cubit).copyWith(isSaving: true), today: today)));

      // Assert
      expect(tester.widget<TextFormField>(nameField()).enabled, isFalse);
      expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNull);
      expect(tester.widget<IconButton>(find.byType(IconButton)).onPressed, isNull);
      expect(tester.widget<GoalImportanceChipsWidget>(find.byType(GoalImportanceChipsWidget)).onSelected, isNull);
    } );
  } );
}
