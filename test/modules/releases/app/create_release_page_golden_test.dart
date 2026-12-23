@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/modules/releases/routes/releases_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/quote_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(sampleWalletAccounts()));
    when(env.cardUseCase.getCards).thenAnswer((_) async => right(<CardEntity>[sampleCard()]));
    when(env.categoryUseCase.getUserCategories).thenAnswer((_) async => right(sampleUserCategories()));
  } );

  tearDown( () async => env.tearDown() );

  for ( final mode in goldenModes ) {
    for ( final type in ReleaseTypeEnum.formTypes ) {
      testWidgets( 'CreateReleasePage golden ${type.name} (${mode.name})', ( tester ) async {
        await pumpRouterApp(tester, routes: ReleasesRoute.getInstance().routes, initialLocation: ReleasesPath().createRelease, initialExtra: type, themeMode: mode);

        await expectGolden(tester, "create_release_page_${type.name}", mode);
      } );
    }

    testWidgets( 'CreateReleasePage golden expense in a category of another currency (${mode.name})', ( tester ) async {
      env.quoteMobx.snapshot = QuoteSnapshot(rates: [buildRate("BRL", "USD", "0.20", quotedAt: DateTime(2026, 11, 15, 9, 45))]);
      await pumpRouterApp(tester, routes: ReleasesRoute.getInstance().routes, initialLocation: ReleasesPath().createRelease, initialExtra: ReleaseTypeEnum.expense, themeMode: mode);
      await tester.tap(find.text("Viagem"));
      await tester.enterText(find.byType(TextFormField).first, "1999");
      await tester.pumpAndSettle();

      await expectGolden(tester, "create_release_page_expense_category_coin", mode);
    } );
  }
}
