@Tags( ['golden'] )
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/settings_path.dart';
import 'package:ithring_vest/modules/settings/routes/settings_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  /// Tall enough to show the whole page (profile, the three sections and the account actions).
  const fullPageSize = Size( 390, 1500 );

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    runInAction(() => env.userMobx.user = buildUser());
  } );

  tearDown( () async => env.tearDown() );

  Future<void> openPage( WidgetTester tester, ThemeMode mode, { Size? size } ) async {
    final router = await pumpRouterApp(
      tester,
      initialLocation: "/",
      themeMode: mode,
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        ...SettingsRoute.getInstance().routes,
      ],
    );
    if ( size != null ) {
      tester.view.physicalSize = size * 3;
    }
    unawaited(router.push(SettingsPath().settings));
    await tester.pumpAndSettle();
  }

  for ( final mode in goldenModes ) {
    testWidgets( 'SettingsPage golden (${mode.name})', ( tester ) async {
      await openPage(tester, mode, size: fullPageSize);

      await expectGolden(tester, "settings_page", mode);
    } );

    testWidgets( 'SettingsPage golden with the load error (${mode.name})', ( tester ) async {
      when(env.coinUseCase.getCoins).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openPage(tester, mode);

      await expectGolden(tester, "settings_page_error", mode);
    } );

    testWidgets( 'SettingsPage golden of the main currency sheet (${mode.name})', ( tester ) async {
      await openPage(tester, mode);
      await tester.tap(find.text("Moeda principal"));
      await tester.pumpAndSettle();

      await expectGolden(tester, "settings_main_coin_sheet", mode);
    } );

    testWidgets( 'SettingsPage golden of the account deletion dialog (${mode.name})', ( tester ) async {
      await openPage(tester, mode, size: fullPageSize);
      await tester.tap(find.text("Excluir minha conta"));
      await tester.pumpAndSettle();

      await expectGolden(tester, "settings_delete_account_dialog", mode);
    } );
  }
}
