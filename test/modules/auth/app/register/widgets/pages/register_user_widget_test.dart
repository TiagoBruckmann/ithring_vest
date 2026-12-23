import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_widget.dart';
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
    await env.setUp(user: UserEntity.empty());
    when(() => env.categoryUseCase.getDefaultCategories()).thenAnswer((_) async => right(sampleDefaultCategories()));
  } );

  tearDown( () async {
    await cubit.close();
    await env.tearDown();
  } );

  /// Rebuilds [RegisterUserWidget] with every new credential state, like the register page.
  Future<void> pumpWidget( WidgetTester tester ) async {
    cubit = RegisterCubit(env.categoryUseCase, env.authUseCase, env.coinUseCase, env.userUseCase, env.cubitUserMobx);
    await pumpApp(
      tester,
      Scaffold(
        body: BlocBuilder<RegisterCubit, RegisterState>(
          bloc: cubit,
          buildWhen: ( previous, current ) => current is! RegisterMessageState,
          builder: ( context, state ) {
            if ( state is RegisterCredentialState ) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: RegisterUserWidget(cubit: cubit, state: state),
              );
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

  Finder field( int index ) => find.byType(TextFormField).at(index);

  group( 'RegisterUserWidget', () {
    testWidgets( 'should list the coins from the liquibase with BRL selected by default', ( tester ) async {
      // Arrange / Act
      await pumpWidget(tester);

      // Assert
      expect(find.text("BRL"), findsOneWidget);
      expect(find.text("USD"), findsOneWidget);
      final theme = Theme.of(tester.element(find.byType(RegisterUserWidget)));
      expect(tester.widget<Text>(find.text("BRL")).style?.color, theme.primaryColor);
      expect(tester.widget<Text>(find.text("USD")).style?.color, theme.colorScheme.onSurface);
    } );

    testWidgets( 'should select the coin tapped by the user', ( tester ) async {
      // Arrange
      await pumpWidget(tester);

      // Act
      await tester.tap(find.text("USD"));
      await tester.pumpAndSettle();

      // Assert
      expect((cubit.state as RegisterCredentialState).defaultCoin.acronym, "USD");
      final theme = Theme.of(tester.element(find.byType(RegisterUserWidget)));
      expect(tester.widget<Text>(find.text("USD")).style?.color, theme.primaryColor);
    } );

    testWidgets( 'should toggle the visibility of the password and of the confirmation', ( tester ) async {
      // Arrange
      await pumpWidget(tester);
      expect(find.byIcon(Icons.visibility_off_outlined), findsNWidgets(2));

      // Act
      await tester.tap(find.byIcon(Icons.visibility_off_outlined).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.visibility_off_outlined).first);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.visibility_outlined), findsNWidgets(2));
      final state = cubit.state as RegisterCredentialState;
      expect(state.obscurePassword, isFalse);
      expect(state.obscureConfirmPassword, isFalse);
    } );

    testWidgets( 'should mark the password rules met by the typed password', ( tester ) async {
      // Arrange
      await pumpWidget(tester);

      // Act
      await tester.enterText(field(2), "Murtagh@2024");
      await tester.enterText(field(3), "Murtagh@2024");
      await tester.tap(find.byIcon(Icons.visibility_off_outlined).first);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byIcon(Icons.check_circle), findsNWidgets(3));
      expect(find.byIcon(Icons.circle_outlined), findsNothing);
    } );

    testWidgets( 'should show the red validations and not register when the form is invalid', ( tester ) async {
      // Arrange
      await pumpWidget(tester);

      // Act
      await tapContinue(tester);

      // Assert
      expect(find.byIcon(Icons.circle_outlined), findsNWidgets(3));
      expect(cubit.state, isA<RegisterCredentialState>());
      verifyNever(() => env.authUseCase.registerUserWithEmail(any(), any()));
      await dismissToasts(tester);
    } );

    testWidgets( 'should register the user with the selected coin and go to the categories step', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.registerUserWithEmail(any(), any())).thenAnswer((_) async => right(buildUser(stepMissing: "categories", isRegisterFinished: false)));
      await pumpWidget(tester);
      await tester.tap(find.text("USD"));
      await tester.pumpAndSettle();

      // Act
      await tester.enterText(field(0), "Murtagh Morzansson");
      await tester.enterText(field(1), "murtagh@example.com");
      await tester.enterText(field(2), "Murtagh@2024");
      await tester.enterText(field(3), "Murtagh@2024");
      await tapContinue(tester);

      // Assert
      final captured = verify(() => env.authUseCase.registerUserWithEmail(captureAny(), "Murtagh@2024")).captured.single as UserEntity;
      expect(captured.name, "Murtagh Morzansson");
      expect(captured.coinAcronym, "USD");
      expect(cubit.state, isA<RegisterCategoriesState>());
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the typed data when the register fails', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.registerUserWithEmail(any(), any())).thenAnswer((_) async => left(UsedEmailFailure("toast.error.server")));
      await pumpWidget(tester);

      // Act
      await tester.enterText(field(0), "Murtagh Morzansson");
      await tester.enterText(field(1), "murtagh@example.com");
      await tester.enterText(field(2), "Murtagh@2024");
      await tester.enterText(field(3), "Murtagh@2024");
      await tapContinue(tester);

      // Assert
      expect(cubit.state, isA<RegisterCredentialState>());
      expect(find.text("murtagh@example.com"), findsOneWidget);
      await dismissToasts(tester);
    } );
  } );
}
