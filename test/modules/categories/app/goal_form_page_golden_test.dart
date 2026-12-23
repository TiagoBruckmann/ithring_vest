@Tags( ['golden'] )
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/modules/categories/routes/categories_route.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/financial_health_fixtures.dart';
import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(env.accountUseCase.getUserAccounts).thenAnswer((_) async => right(<AccountEntity>[
      sampleAccount(id: "account"),
      sampleAccount(id: "avenue", name: "Avenue", coin: usd),
    ]));
  } );

  tearDown( () async => env.tearDown() );

  Future<void> openPage( WidgetTester tester, ThemeMode mode, { GoalEntity? edit } ) async {
    await env.accountMobx.getAccounts();
    await pumpRouterApp(
      tester,
      themeMode: mode,
      initialLocation: "/",
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        ...CategoriesRoute.getInstance().routes,
      ],
    );
    unawaited(Session.navigation.push(CategoriesPath().goalForm, object: edit));
    await tester.pumpAndSettle();
  }

  for ( final mode in goldenModes ) {
    testWidgets( 'GoalFormPage golden of a new goal (${mode.name})', ( tester ) async {
      await openPage(tester, mode);

      await expectGolden(tester, "goal_form_page", mode);
    } );

    testWidgets( 'GoalFormPage golden of the edition (${mode.name})', ( tester ) async {
      await openPage(tester, mode, edit: buildGoal(importance: GoalImportanceEnum.high, deadline: DateTime.utc(2027, 6, 30, 12)));

      await expectGolden(tester, "goal_form_page_edit", mode);
    } );
  }
}
