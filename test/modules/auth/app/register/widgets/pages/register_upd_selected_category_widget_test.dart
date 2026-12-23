import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_upd_selected_category_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../../helpers/modules_test_helpers.dart';
import '../../../../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;
  late RegisterCubit cubit;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp(user: buildUser(stepMissing: StepMissingEnum.categoriesSelected.name, isRegisterFinished: false));
    when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(sampleUserCategories()));
  } );

  tearDown( () async {
    await cubit.close();
    await env.tearDown();
  } );

  Future<void> pumpWidget( WidgetTester tester ) async {
    cubit = RegisterCubit(env.categoryUseCase, env.authUseCase, env.coinUseCase, env.userUseCase, env.cubitUserMobx);
    await pumpApp(
      tester,
      Scaffold(
        body: BlocBuilder<RegisterCubit, RegisterState>(
          bloc: cubit,
          buildWhen: ( previous, current ) => current is! RegisterMessageState,
          builder: ( context, state ) {
            if ( state is RegisterCategoriesSelectedState ) {
              return RegisterUpdSelectedCategoryWidget(cubit: cubit, state: state);
            }

            return Text(state.runtimeType.toString());
          },
        ),
      ),
    );
  }

  Future<void> tapContinue( WidgetTester tester ) async {
    await tester.ensureVisible(find.byType(DefaultButton));
    await tester.tap(find.descendant(of: find.byType(DefaultButton), matching: find.byType(ElevatedButton)));
    await tester.pumpAndSettle();
  }

  List<CategoryEntity> categories() => ( cubit.state as RegisterCategoriesSelectedState ).categories;

  group( 'RegisterUpdSelectedCategoryWidget', () {
    testWidgets( 'should show the monthly limit of each category with its own currency', ( tester ) async {
      // Arrange / Act
      await pumpWidget(tester);

      // Assert
      expect(find.byType(Card), findsWidgets);
      expect(find.text("R\$ 8.000,00"), findsOneWidget);
      expect(find.text("R\$ 2.500,00"), findsOneWidget);
      expect(find.text("\$ 500.00"), findsOneWidget);
      // Only the category outside the user's currency shows the currency selector.
      expect(find.byType(PopupMenuButton<CoinEntity>), findsOneWidget);
      expect(find.text("USD"), findsOneWidget);
    } );

    testWidgets( 'should keep the typed limit in minor units with the category separators', ( tester ) async {
      // Arrange
      await pumpWidget(tester);

      // Act
      await tester.enterText(find.byType(TextFormField).first, "R\$ 1.234,56");
      await tester.pump();

      // Assert
      expect(categories().first.valueLimit, 123456);
    } );

    testWidgets( 'should show the currency selector when the category stops using the default currency', ( tester ) async {
      // Arrange
      await pumpWidget(tester);

      // Act
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();

      // Assert
      expect(categories().first.isDefaultCoin, isFalse);
      expect(find.byType(PopupMenuButton<CoinEntity>), findsNWidgets(2));
    } );

    testWidgets( 'should change the category currency with the selected coin', ( tester ) async {
      // Arrange
      await pumpWidget(tester);

      // Act
      await tester.tap(find.byType(PopupMenuButton<CoinEntity>));
      await tester.pumpAndSettle();
      await tester.tap(find.text("BRL").last);
      await tester.pumpAndSettle();

      // Assert
      expect(categories().last.coinAcronym, "BRL");
      expect(categories().last.decimalSeparator, ",");
    } );

    testWidgets( 'should show the error toast and not save when a limit is zero', ( tester ) async {
      // Arrange
      await pumpWidget(tester);
      ( cubit.state as RegisterCategoriesSelectedState ).getController("salary")?.updateValue(0);
      await tester.pump();

      // Act
      await tapContinue(tester);

      // Assert
      verifyNever(() => env.categoryUseCase.updateUserCategories(any(), user: any(named: "user")));
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should save the limits and go to the accounts step when the form is valid', ( tester ) async {
      // Arrange
      when(() => env.categoryUseCase.updateUserCategories(any(), user: any(named: "user"))).thenAnswer((_) async => right(null));
      await pumpWidget(tester);

      // Act
      await tapContinue(tester);

      // Assert
      verify(() => env.categoryUseCase.updateUserCategories(any(), user: any(named: "user"))).called(1);
      expect(cubit.state, isA<RegisterAccountsState>());
    } );

    testWidgets( 'should keep the step when saving the limits fails', ( tester ) async {
      // Arrange
      when(() => env.categoryUseCase.updateUserCategories(any(), user: any(named: "user"))).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await pumpWidget(tester);

      // Act
      await tapContinue(tester);

      // Assert
      expect(cubit.state, isA<RegisterCategoriesSelectedState>());
    } );
  } );
}
