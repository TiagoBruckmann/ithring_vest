@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/modules/dashboard/app/dashboard_page.dart';
import 'package:mobx/mobx.dart' show runInAction;
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    runInAction(() {
      env.userMobx.user = buildUser();
      env.userMobx.greeting = "morning";
    });
    when(env.accountUseCase.getUserAccounts).thenAnswer((_) async => right(sampleWalletAccounts()));
    when(env.categoryUseCase.getUserCategories).thenAnswer((_) async => right(sampleUserCategories()));
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    testWidgets( 'DashboardPage golden (${mode.name})', ( tester ) async {
      await pumpApp(tester, const DashboardPage(), themeMode: mode);

      await expectGolden(tester, "dashboard_page", mode);
    } );
  }
}
