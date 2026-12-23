import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_category_widget.dart';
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
    await env.setUp(user: buildUser(stepMissing: StepMissingEnum.categories.name, isRegisterFinished: false));
  } );

  tearDown( () async {
    await cubit.close();
    await env.tearDown();
  } );

  Future<void> pumpWidget( WidgetTester tester, List<CategoryEntity> categories ) async {
    when(() => env.categoryUseCase.getDefaultCategories()).thenAnswer((_) async => right(categories));
    cubit = RegisterCubit(env.categoryUseCase, env.authUseCase, env.coinUseCase, env.userUseCase, env.cubitUserMobx);
    await pumpApp(
      tester,
      Scaffold(
        body: BlocBuilder<RegisterCubit, RegisterState>(
          bloc: cubit,
          buildWhen: ( previous, current ) => current is! RegisterMessageState,
          builder: ( context, state ) {
            if ( state is RegisterCategoriesState ) {
              return RegisterUserCategoryWidget(cubit: cubit, state: state);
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

  group( 'RegisterUserCategoryWidget', () {
    testWidgets( 'should split the default categories in revenue, essential and other grids', ( tester ) async {
      // Arrange / Act
      await pumpWidget(tester, sampleDefaultCategories());

      // Assert
      expect(find.byType(GridView), findsNWidgets(3));
      expect(find.text("Salário"), findsOneWidget);
      expect(find.text("Moradia"), findsOneWidget);
      expect(find.text("Mercado e Alimentação"), findsOneWidget);
      expect(find.text("Lazer"), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing);
    } );

    testWidgets( 'should hide the grid of a group without categories', ( tester ) async {
      // Arrange / Act
      await pumpWidget(tester, sampleDefaultCategories().where((category) => category.isRevenue).toList());

      // Assert
      expect(find.byType(GridView), findsOneWidget);
    } );

    testWidgets( 'should select and unselect a category when it is tapped', ( tester ) async {
      // Arrange
      await pumpWidget(tester, sampleDefaultCategories());

      // Act
      await tester.tap(find.text("Salário"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.check), findsOneWidget);

      // Act
      await tester.tap(find.text("Salário"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.check), findsNothing);
    } );

    testWidgets( 'should not save when there is no revenue or essential category selected', ( tester ) async {
      // Arrange
      await pumpWidget(tester, sampleDefaultCategories());

      // Act
      await tapContinue(tester);

      // Assert
      verifyNever(() => env.categoryUseCase.createUserCategories(any(), user: any(named: "user")));
      expect(cubit.state, isA<RegisterCategoriesState>());
    } );

    testWidgets( 'should save only the selected categories and go to the limits step', ( tester ) async {
      // Arrange
      when(() => env.categoryUseCase.createUserCategories(any(), user: any(named: "user"))).thenAnswer((_) async => right(sampleUserCategories()));
      await pumpWidget(tester, sampleDefaultCategories(selected: true));

      // Act
      await tapContinue(tester);

      // Assert
      final saved = verify(() => env.categoryUseCase.createUserCategories(captureAny(), user: any(named: "user"))).captured.single as List<CategoryEntity>;
      expect(saved.map((category) => category.id), ["salary", "house"]);
      expect(cubit.state, isA<RegisterCategoriesSelectedState>());
    } );
  } );
}
