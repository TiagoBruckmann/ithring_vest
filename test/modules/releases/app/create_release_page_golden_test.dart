@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/modules/releases/routes/releases_route.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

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
    for ( final type in ReleaseTypeEnum.values ) {
      testWidgets( 'CreateReleasePage golden ${type.name} (${mode.name})', ( tester ) async {
        await pumpRouterApp(tester, routes: ReleasesRoute.getInstance().routes, initialLocation: ReleasesPath().createRelease, initialExtra: type, themeMode: mode);

        await expectGolden(tester, "create_release_page_${type.name}", mode);
      } );
    }
  }
}
