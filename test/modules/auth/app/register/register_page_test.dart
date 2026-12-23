import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/dash_path.dart';
import 'package:ithring_vest/design_system/widgets/loading_overlay_widget.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_account_widget.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_credit_card_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/register_page.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_upd_selected_category_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_category_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;

  tearDown( () async => env.tearDown() );

  Future<void> setUpStep( String step ) async {
    env = ModulesTestEnv();
    await env.setUp(user: step.isEmpty ? UserEntity.empty() : buildUser(stepMissing: step, isRegisterFinished: false));
    when(() => env.categoryUseCase.getDefaultCategories()).thenAnswer((_) async => right(sampleDefaultCategories()));
    when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(sampleUserCategories()));
  }

  Future<void> pumpRegister( WidgetTester tester, { Widget Function( Widget page )? wrap } ) async {
    const page = RegisterPage();
    await pumpApp(tester, wrap?.call(page) ?? page, routes: [DashPath().dashboard]);
  }

  RegisterCubit cubitOf( WidgetTester tester ) => BlocProvider.of<RegisterCubit>(tester.element(find.byType(VerifyConnectionWidget)));

  group( 'RegisterPage', () {
    testWidgets( 'should start with the credentials step for a new user', ( tester ) async {
      // Arrange
      await setUpStep("");

      // Act
      await pumpRegister(tester);

      // Assert
      expect(find.byType(RegisterUserWidget), findsOneWidget);
      expect(find.text("Criar conta"), findsOneWidget);
    } );

    testWidgets( 'should show the loading while the coins are loaded', ( tester ) async {
      // Arrange
      await setUpStep("");
      final completer = Completer<Either<Failure, List<CoinEntity>>>();
      when(() => env.coinUseCase.getCoins()).thenAnswer((_) => completer.future);

      // Act
      await pumpRegister(tester, wrap: ( page ) => TickerMode(enabled: false, child: page));

      // Assert
      expect(tester.widget<LoadingOverlayWidget>(find.byType(LoadingOverlayWidget)).isLoading, isTrue);
      expect(find.byType(RegisterUserWidget), findsNothing);

      // Act
      completer.complete(right(sampleCoins));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(RegisterUserWidget), findsOneWidget);
    } );

    testWidgets( 'should resume at the categories selection', ( tester ) async {
      // Arrange
      await setUpStep(StepMissingEnum.categories.name);

      // Act
      await pumpRegister(tester);

      // Assert
      expect(find.byType(RegisterUserCategoryWidget), findsOneWidget);
    } );

    testWidgets( 'should show the error toast when the default categories cannot be loaded', ( tester ) async {
      // Arrange
      await setUpStep(StepMissingEnum.categories.name);
      when(() => env.categoryUseCase.getDefaultCategories()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await pumpRegister(tester);

      // Assert
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.byType(RegisterUserCategoryWidget), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should go through limits, account and card steps until the dashboard', ( tester ) async {
      // Arrange
      await setUpStep(StepMissingEnum.categoriesSelected.name);
      when(() => env.categoryUseCase.updateUserCategories(any(), user: any(named: "user"))).thenAnswer((_) async => right(null));
      when(() => env.userUseCase.finishRegister(any())).thenAnswer((_) async => right(buildUser()));
      await pumpRegister(tester);
      expect(find.byType(RegisterUpdSelectedCategoryWidget), findsOneWidget);
      final cubit = cubitOf(tester);

      // Act: limits saved
      await cubit.validateUpdSelectedCategories();
      await tester.pumpAndSettle();

      // Assert: success toast and the account form loaded with the register type accounts
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      expect(find.byType(RegisterAccountWidget), findsOneWidget);
      verify(() => env.typeAccountUseCase.getUserRegisterTypeAccounts()).called(1);
      await dismissToasts(tester);

      // Act: account saved by the store
      cubit.onAccountCreated();
      await tester.pumpAndSettle();

      // Assert: the card step loads its own data (it must not reuse the account step state)
      expect(find.byType(RegisterCreditCardWidget), findsOneWidget);
      verify(() => env.accountUseCase.getUserAccounts()).called(1);

      // Act: card skipped
      await cubit.skipCreditCard();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(DashPath().dashboard)), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should go to the dashboard after the card is created', ( tester ) async {
      // Arrange
      await setUpStep(StepMissingEnum.creditCard.name);
      await pumpRegister(tester);
      expect(find.byType(RegisterCreditCardWidget), findsOneWidget);

      // Act
      cubitOf(tester).onCardCreated();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(DashPath().dashboard)), findsOneWidget);
    } );

    testWidgets( 'should resume at the account step', ( tester ) async {
      // Arrange
      await setUpStep(StepMissingEnum.accounts.name);

      // Act
      await pumpRegister(tester);

      // Assert: the cubit emits the step in its constructor, so the type accounts are loaded on mount
      expect(find.byType(RegisterAccountWidget), findsOneWidget);
      verify(() => env.typeAccountUseCase.getUserRegisterTypeAccounts()).called(1);
      verifyNever(() => env.typeAccountUseCase.getAllTypeAccounts());
    } );

    testWidgets( 'should show the loading until the register type accounts are loaded', ( tester ) async {
      // Arrange
      await setUpStep(StepMissingEnum.accounts.name);
      final completer = Completer<Either<Failure, List<TypeAccountEntity>>>();
      when(() => env.typeAccountUseCase.getUserRegisterTypeAccounts()).thenAnswer((_) => completer.future);

      // Act
      await pumpRegister(tester, wrap: ( page ) => TickerMode(enabled: false, child: page));

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(RegisterAccountWidget), findsNothing);

      // Act
      completer.complete(right(sampleTypeAccounts()));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(RegisterAccountWidget), findsOneWidget);
    } );

    testWidgets( 'should not build the step when the page is closed before the data is loaded', ( tester ) async {
      // Arrange
      await setUpStep(StepMissingEnum.accounts.name);
      final completer = Completer<Either<Failure, List<TypeAccountEntity>>>();
      when(() => env.typeAccountUseCase.getUserRegisterTypeAccounts()).thenAnswer((_) => completer.future);
      await pumpRegister(tester, wrap: ( page ) => TickerMode(enabled: false, child: page));

      // Act
      await tester.pumpWidget(const SizedBox.shrink());
      completer.complete(right(sampleTypeAccounts()));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(RegisterAccountWidget), findsNothing);
      expect(tester.takeException(), isNull);
    } );

    testWidgets( 'should load the accounts of the card form when it resumes at the card step', ( tester ) async {
      // Arrange
      await setUpStep(StepMissingEnum.creditCard.name);

      // Act
      await pumpRegister(tester);

      // Assert
      expect(find.byType(RegisterCreditCardWidget), findsOneWidget);
      verify(() => env.accountUseCase.getUserAccounts()).called(1);
    } );
  } );
}
