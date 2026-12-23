import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/auth_path.dart';
import 'package:ithring_vest/core/routes/paths/settings_path.dart';
import 'package:ithring_vest/modules/settings/app/release_notes_page.dart';
import 'package:ithring_vest/modules/settings/app/settings_page.dart';
import 'package:ithring_vest/modules/settings/routes/settings_route.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
    registerFallbackValue(brl);
  } );

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    runInAction(() => env.userMobx.user = buildUser());
    when(() => env.userUseCase.updateMainCoin(any(), any())).thenAnswer((invocation) async {
      final user = invocation.positionalArguments.first as UserEntity;
      return right(user.copyWith(coin: invocation.positionalArguments.last as CoinEntity));
    });
    when(() => env.authUseCase.logout()).thenAnswer((_) async => right(null));
    when(() => env.authUseCase.deleteAccount(any())).thenAnswer((_) async => right(null));
  } );

  tearDown( () async => env.tearDown() );

  /// Opens the page over a "home" route, as the dashboard opens it.
  Future<void> openPage( WidgetTester tester ) async {
    final router = await pumpRouterApp(
      tester,
      initialLocation: "/",
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        GoRoute(path: AuthPath.loginPath.presentation, builder: ( context, state ) => const Scaffold(body: Text("presentation"))),
        ...SettingsRoute.getInstance().routes,
      ],
    );
    unawaited(router.push(SettingsPath().settings));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo( WidgetTester tester, Finder finder ) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  group( 'SettingsPage', () {
    testWidgets( 'should show the profile and the sections in the product order', ( tester ) async {
      // Act
      await openPage(tester);

      // Assert
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.text("Configurações"), findsOneWidget);
      expect(find.text("Meu perfil"), findsOneWidget);
      expect(find.text("MU"), findsNothing);
      expect(find.text("M"), findsOneWidget);
      expect(find.text("Murtagh"), findsOneWidget);
      expect(find.text("murtagh@example.com"), findsOneWidget);
      expect(find.text("Membro desde"), findsOneWidget);
      expect(find.text("Maio de 2024"), findsOneWidget);
      expect(find.text("BRL · R\$"), findsOneWidget);

      await scrollTo(tester, find.text("Sobre o aplicativo"));
      final preferences = tester.getTopLeft(find.text("Preferências")).dy;
      final support = tester.getTopLeft(find.text("Suporte e ajuda")).dy;
      final about = tester.getTopLeft(find.text("Sobre o aplicativo")).dy;
      expect(preferences, lessThan(support));
      expect(support, lessThan(about));
    } );

    testWidgets( 'should show the items without destination as coming soon and the version', ( tester ) async {
      // Act
      await openPage(tester);
      await scrollTo(tester, find.text("Termos de uso"));

      // Assert
      expect(find.text("Em breve"), findsNWidgets(6));
      expect(find.text("1.0.0"), findsOneWidget);
    } );

    testWidgets( 'should open the release notes from "Novidades"', ( tester ) async {
      // Arrange
      await openPage(tester);
      await scrollTo(tester, find.text("Novidades"));

      // Act
      await tester.tap(find.text("Novidades"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ReleaseNotesPage), findsOneWidget);
      expect(find.text("Versão 1.1.0"), findsOneWidget);
    } );

    testWidgets( 'should show the error and load the settings again on retry', ( tester ) async {
      // Arrange
      when(env.coinUseCase.getCoins).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openPage(tester);
      expect(find.text("Não foi possível carregar as configurações."), findsOneWidget);
      when(env.coinUseCase.getCoins).thenAnswer((_) async => right(const [brl, usd]));

      // Act
      await tester.tap(find.text("Tentar novamente"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Meu perfil"), findsOneWidget);
    } );

    testWidgets( 'should change the main currency after the confirmation and reload the user data', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tester.tap(find.text("Moeda principal"));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      await tester.tap(find.text("Dólar Americano"));
      await tester.pumpAndSettle();
      expect(find.text("Trocar moeda principal"), findsOneWidget);
      expect(find.textContaining("exibidos em USD"), findsOneWidget);
      await tester.tap(find.text("Confirmar"));
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.userUseCase.updateMainCoin(any(), usd)).called(1);
      expect(env.userMobx.user.coinAcronym, "USD");
      expect(Session.user.coinAcronym, "USD");
      expect(find.text("USD · \$"), findsOneWidget);
      expect(find.text("Moeda principal atualizada."), findsOneWidget);
      verify(() => env.accountUseCase.getUserAccounts()).called(greaterThanOrEqualTo(1));
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the currency when the change is canceled', ( tester ) async {
      // Arrange
      await openPage(tester);
      await tester.tap(find.text("Moeda principal"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Dólar Americano"));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text("Cancelar"));
      await tester.pumpAndSettle();

      // Assert
      verifyNever(() => env.userUseCase.updateMainCoin(any(), any()));
      expect(find.text("BRL · R\$"), findsOneWidget);
    } );

    testWidgets( 'should do nothing when the current currency is chosen', ( tester ) async {
      // Arrange
      await openPage(tester);
      await tester.tap(find.text("Moeda principal"));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text("Real Brasileiro"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Trocar moeda principal"), findsNothing);
      verifyNever(() => env.userUseCase.updateMainCoin(any(), any()));
    } );

    testWidgets( 'should show the failure when the currency cannot be saved', ( tester ) async {
      // Arrange
      when(() => env.userUseCase.updateMainCoin(any(), any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openPage(tester);
      await tester.tap(find.text("Moeda principal"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Dólar Americano"));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text("Confirmar"));
      await tester.pumpAndSettle();

      // Assert
      expect(env.userMobx.user.coinAcronym, "BRL");
      expect(find.text("BRL · R\$"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should sign out after the confirmation and go to the presentation', ( tester ) async {
      // Arrange
      await openPage(tester);
      await scrollTo(tester, find.text("Desconectar conta"));

      // Act
      await tester.tap(find.text("Desconectar conta"));
      await tester.pumpAndSettle();
      expect(find.text("Sair da conta"), findsOneWidget);
      await tester.tap(find.text("Confirmar"));
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.authUseCase.logout()).called(1);
      expect(find.text("presentation"), findsOneWidget);
      expect(Session.user.id, isEmpty);
    } );

    testWidgets( 'should delete the account with the password and go to the presentation', ( tester ) async {
      // Arrange
      await openPage(tester);
      await scrollTo(tester, find.text("Excluir minha conta"));
      await tester.tap(find.text("Excluir minha conta"));
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(TextButton, "Excluir conta");
      expect(tester.widget<TextButton>(confirm).onPressed, isNull);

      // Act
      await tester.enterText(find.byType(TextField), "secret123");
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.authUseCase.deleteAccount("secret123")).called(1);
      expect(find.text("presentation"), findsOneWidget);
      expect(find.text("Sua conta foi excluída."), findsOneWidget);
      expect(Session.user.id, isEmpty);
      await dismissToasts(tester);
    } );

    testWidgets( 'should stay on the page and show the message when the password is wrong', ( tester ) async {
      // Arrange
      when(() => env.authUseCase.deleteAccount(any())).thenAnswer((_) async => left(UserPwdNotFoundFailure("validations.invalid.current_password")));
      await openPage(tester);
      await scrollTo(tester, find.text("Excluir minha conta"));
      await tester.tap(find.text("Excluir minha conta"));
      await tester.pumpAndSettle();

      // Act
      await tester.enterText(find.byType(TextField), "wrong");
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, "Excluir conta"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.text("Senha incorreta."), findsOneWidget);
      expect(Session.user.id, "uid");
      await dismissToasts(tester);
    } );

    testWidgets( 'should close the deletion dialog without deleting on cancel', ( tester ) async {
      // Arrange
      await openPage(tester);
      await scrollTo(tester, find.text("Excluir minha conta"));
      await tester.tap(find.text("Excluir minha conta"));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), "secret123");
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), "");
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text("Cancelar"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(TextField), findsNothing);
      verifyNever(() => env.authUseCase.deleteAccount(any()));
    } );
  } );
}
