@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_category_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../../../helpers/modules_test_helpers.dart';
import '../../../../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;
  late RegisterCubit cubit;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    cubit = RegisterCubit(env.categoryUseCase, env.authUseCase, env.coinUseCase, env.userUseCase, env.cubitUserMobx);
  } );

  tearDown( () async {
    await cubit.close();
    await env.tearDown();
  } );

  for ( final mode in goldenModes ) {
    testWidgets( 'RegisterUserCategoryWidget golden with salary selected (${mode.name})', ( tester ) async {
      final categories = <CategoryEntity>[
        ...sampleDefaultCategories().take(1).map((category) => category.copyWith(isSelected: true)),
        ...sampleDefaultCategories().skip(1),
      ];

      await pumpApp(
        tester,
        Scaffold(body: RegisterUserCategoryWidget(cubit: cubit, state: RegisterCategoriesState(categories: categories))),
        themeMode: mode,
      );

      await expectGolden(tester, "register_user_category_widget", mode);
    } );
  }
}
