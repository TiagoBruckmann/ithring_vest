@Tags( ['golden'] )
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/routes/paths/settings_path.dart';
import 'package:ithring_vest/modules/settings/routes/settings_route.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'ReleaseNotesPage golden (${mode.name})', ( tester ) async {
      final router = await pumpRouterApp(
        tester,
        initialLocation: "/",
        themeMode: mode,
        routes: [
          GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
          ...SettingsRoute.getInstance().routes,
        ],
      );
      unawaited(router.push(SettingsPath().releaseNotes));
      await tester.pumpAndSettle();

      await expectGolden(tester, "release_notes_page", mode);
    } );
  }
}
