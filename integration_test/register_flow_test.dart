import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_harness.dart';
import 'helpers/integration_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness app;

  setUpAll(setUpFlowEnvironment);

  setUp( () async {
    app = AppHarness();
    await app.setUp();

    when(() => app.authUseCase.registerUserWithEmail(any(), any()))
        .thenAnswer((_) async => right(buildUser(stepMissing: "categories", isRegisterFinished: false)));
    when(() => app.categoryUseCase.createUserCategories(any(), user: any(named: "user")))
        .thenAnswer((_) async => right(userCategories()));
    when(() => app.categoryUseCase.updateUserCategories(any(), user: any(named: "user")))
        .thenAnswer((_) async => const Right<Failure, void>(null));
    when(() => app.accountUseCase.createUserAccount(any(), user: any(named: "user"))).thenAnswer((invocation) async {
      final account = invocation.positionalArguments.first as AccountEntity;
      final saved = buildAccount(id: "main", name: account.name, isDefault: account.isDefault);
      app.accounts = [saved];
      return right(saved);
    });
    when(() => app.cardUseCase.createCard(any(), user: any(named: "user"))).thenAnswer((invocation) async {
      final card = invocation.positionalArguments.first as CardEntity;
      app.cards = [card];
      return right(card);
    });
    when(() => app.userUseCase.finishRegister(any())).thenAnswer((_) async => right(buildUser()));
  } );

  tearDown( () => app.dispose() );

  Finder continueButton() => find.widgetWithText(ElevatedButton, tr("shared.btn_continue"));

  Future<void> fillCredentials( WidgetTester tester ) async {
    await tester.enterText(find.byType(TextFormField).at(0), "Murtagh Morzansson");
    await tester.enterText(find.byType(TextFormField).at(1), testEmail);
    await tester.enterText(find.byType(TextFormField).at(2), testPassword);
    await tester.enterText(find.byType(TextFormField).at(3), testPassword);
    await tester.pumpAndSettle();
  }

  /// Presentation -> credentials -> categories -> selected categories -> accounts.
  Future<void> goToAccountsStep( WidgetTester tester ) async {
    await pumpIthringVestApp(tester);
    await tapVisible(tester, find.text(tr("pages.login.presentation.create_account")));

    await fillCredentials(tester);
    await tapVisible(tester, continueButton());
    expect(find.text(tr("pages.login.register_categories.welcome")), findsOneWidget);

    await tapVisible(tester, find.text(salaryCategory.name));
    await tapVisible(tester, find.text(houseCategory.name));
    await tapVisible(tester, continueButton());
    expect(find.text(tr("pages.login.upd_selected_categories.welcome")), findsOneWidget);

    await tapVisible(tester, continueButton());
    expect(find.text(tr("pages.login.register_account.welcome")), findsOneWidget);
  }

  /// Accounts -> credit card step.
  Future<void> createMainAccount( WidgetTester tester ) async {
    await tester.enterText(find.byType(TextFormField).at(0), "Itau");
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text(tr("default_type_account.checking_account")));
    await tapVisible(tester, continueButton());
    expect(find.text(tr("pages.login.register_card.welcome")), findsOneWidget);
  }

  group( 'Register flow', () {
    testWidgets( 'should go through every step and open the dashboard when the credit card is skipped', ( tester ) async {
      // Act
      await goToAccountsStep(tester);
      await createMainAccount(tester);
      await tapVisible(tester, find.text(tr("pages.login.register_card.skip_title")));

      // Assert
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsOneWidget);
      expect(Session.user.isRegisterFinished, isTrue);

      final user = verify(() => app.authUseCase.registerUserWithEmail(captureAny(), testPassword)).captured.single as UserEntity;
      expect(user.coinAcronym, brl.acronym);
      expect(user.stepMissing, "categories");

      final selected = verify(() => app.categoryUseCase.createUserCategories(captureAny(), user: any(named: "user"))).captured.single as List<CategoryEntity>;
      expect(selected.map((category) => category.id), ["salary", "house"]);

      final account = verify(() => app.accountUseCase.createUserAccount(captureAny(), user: any(named: "user"))).captured.single as AccountEntity;
      expect(account.name, "Itau");
      expect(account.isDefault, isTrue);
      expect(account.father, isEmpty);
      expect(account.coinAcronym, brl.acronym);
      expect(account.decimalPlaces, brl.decimalPlaces);

      verify(() => app.userUseCase.finishRegister(any())).called(1);
      verifyNever(() => app.cardUseCase.createCard(any(), user: any(named: "user")));

      await finishFlow(tester);
    } );

    testWidgets( 'should finish the register with a credit card linked to the main account', ( tester ) async {
      // Arrange
      await goToAccountsStep(tester);
      await createMainAccount(tester);

      // Act
      await tester.enterText(find.byType(TextFormField).at(0), "Visa Gold");
      await tester.enterText(find.byType(TextFormField).at(1), "150000");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(ElevatedButton, tr("pages.login.register_card.btn")));

      // Assert
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsOneWidget);
      expect(Session.user.isRegisterFinished, isTrue);

      final card = verify(() => app.cardUseCase.createCard(captureAny(), user: any(named: "user"))).captured.single as CardEntity;
      expect(card.name, "Visa Gold");
      expect(card.accountId, "main");
      expect(card.valueLimitInCents, 150000);
      expect(card.coinAcronym, brl.acronym);
      expect(card.closedDate, lessThan(card.dueDate));
      verifyNever(() => app.userUseCase.finishRegister(any()));

      await finishFlow(tester);
    } );

    testWidgets( 'should keep the typed data and show the error when the e-mail is already in use', ( tester ) async {
      // Arrange
      when(() => app.authUseCase.registerUserWithEmail(any(), any()))
          .thenAnswer((_) async => left(UsedEmailFailure("validations.invalid.email_already_in_use")));
      await pumpIthringVestApp(tester);
      await tapVisible(tester, find.text(tr("pages.login.presentation.create_account")));

      // Act
      await fillCredentials(tester);
      await tapVisible(tester, continueButton());

      // Assert
      expect(find.text(tr("validations.invalid.email_already_in_use")), findsOneWidget);
      expect(find.text(tr("pages.login.register.welcome")), findsOneWidget);
      expect(find.text("Murtagh Morzansson"), findsOneWidget);
      expect(Session.user.id, isEmpty);
      verifyNever(app.categoryUseCase.getDefaultCategories);

      await finishFlow(tester);
    } );

    testWidgets( 'should not save the categories without a revenue and an essential expense', ( tester ) async {
      // Arrange
      app.signIn(buildUser(stepMissing: "categories", isRegisterFinished: false));
      await pumpIthringVestApp(tester);

      // Act
      await tapVisible(tester, find.text(salaryCategory.name));
      await tapVisible(tester, continueButton());

      // Assert
      expect(find.text(tr("toast.error.categories")), findsOneWidget);
      expect(find.text(tr("pages.login.register_categories.welcome")), findsOneWidget);
      verifyNever(() => app.categoryUseCase.createUserCategories(any(), user: any(named: "user")));

      await finishFlow(tester);
    } );

    testWidgets( 'should resume at the categories and stay there when saving them fails', ( tester ) async {
      // Arrange
      app.signIn(buildUser(stepMissing: "categories", isRegisterFinished: false));
      when(() => app.categoryUseCase.createUserCategories(any(), user: any(named: "user")))
          .thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await pumpIthringVestApp(tester);

      // Act
      await tapVisible(tester, find.text(salaryCategory.name));
      await tapVisible(tester, find.text(houseCategory.name));
      await tapVisible(tester, continueButton());

      // Assert
      expect(find.text(tr("toast.error.server")), findsOneWidget);
      expect(find.text(tr("pages.login.register_categories.welcome")), findsOneWidget);
      expect(Session.user.stepMissing, "categories");

      await finishFlow(tester);
    } );

    testWidgets( 'should resume at the credit card and stay there when skipping fails', ( tester ) async {
      // Arrange
      app
        ..signIn(buildUser(stepMissing: "creditCard", isRegisterFinished: false))
        ..accounts = [buildAccount(id: "main", name: "Itau", isDefault: true)];
      when(() => app.userUseCase.finishRegister(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await pumpIthringVestApp(tester);
      expect(find.text(tr("pages.login.register_card.welcome")), findsOneWidget);

      // Act
      await tapVisible(tester, find.text(tr("pages.login.register_card.skip_title")));

      // Assert
      expect(find.text(tr("toast.error.server")), findsOneWidget);
      expect(find.text(tr("pages.login.register_card.skip_title")), findsOneWidget);
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsNothing);
      expect(Session.user.isRegisterFinished, isFalse);

      await finishFlow(tester);
    } );

    testWidgets( 'should keep the user on the register when he tries to open the dashboard before finishing', ( tester ) async {
      // Arrange
      app.signIn(buildUser(stepMissing: "accounts", isRegisterFinished: false));
      await pumpIthringVestApp(tester);

      // Act
      Session.navigation.go("/dashboard");
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(tr("pages.login.register_account.welcome")), findsOneWidget);
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsNothing);

      await finishFlow(tester);
    } );

    testWidgets( 'should load the default type accounts when the app is reopened at the account step', ( tester ) async {
      // Arrange
      app.signIn(buildUser(stepMissing: "accounts", isRegisterFinished: false));

      // Act
      await pumpIthringVestApp(tester);

      // Assert
      expect(find.text(tr("pages.login.register_account.welcome")), findsOneWidget);
      expect(find.text(tr("default_type_account.checking_account")), findsOneWidget);
      verify(() => app.typeAccountUseCase.getUserRegisterTypeAccounts()).called(1);

      // Act: the account can be created and the register moves on
      await createMainAccount(tester);

      // Assert
      final account = verify(() => app.accountUseCase.createUserAccount(captureAny(), user: any(named: "user"))).captured.single as AccountEntity;
      expect(account.name, "Itau");

      await finishFlow(tester);
    } );

    testWidgets( 'should link the card to the main account when the app is reopened at the card step', ( tester ) async {
      // Arrange
      app
        ..signIn(buildUser(stepMissing: "creditCard", isRegisterFinished: false))
        ..accounts = [buildAccount(id: "main", name: "Itau", isDefault: true)];
      await pumpIthringVestApp(tester);
      expect(find.text(tr("pages.login.register_card.welcome")), findsOneWidget);

      // Act
      await tester.enterText(find.byType(TextFormField).at(0), "Visa Gold");
      await tester.enterText(find.byType(TextFormField).at(1), "150000");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(ElevatedButton, tr("pages.login.register_card.btn")));

      // Assert
      expect(find.text(tr("pages.dashboard.total_patrimony")), findsOneWidget);
      final card = verify(() => app.cardUseCase.createCard(captureAny(), user: any(named: "user"))).captured.single as CardEntity;
      expect(card.accountId, "main");

      await finishFlow(tester);
    } );
  } );
}
