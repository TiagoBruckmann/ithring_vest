@Tags( ['golden'] )
library;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_upd_selected_category_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../../helpers/modules_test_helpers.dart';
import '../../../../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;
  late RegisterCubit cubit;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp(user: buildUser(stepMissing: StepMissingEnum.categoriesSelected.name, isRegisterFinished: false));
    when(env.categoryUseCase.getUserCategories).thenAnswer((_) async => right(sampleUserCategories()));
  } );

  tearDown( () async {
    await cubit.close();
    await env.tearDown();
  } );

  for ( final mode in goldenModes ) {
    testWidgets( 'RegisterUpdSelectedCategoryWidget golden with BRL and USD limits (${mode.name})', ( tester ) async {
      cubit = RegisterCubit(env.categoryUseCase, env.authUseCase, env.coinUseCase, env.userUseCase, env.cubitUserMobx);

      await pumpApp(
        tester,
        Scaffold(
          body: BlocBuilder<RegisterCubit, RegisterState>(
            bloc: cubit,
            builder: ( context, state ) => ( state is RegisterCategoriesSelectedState )
                ? RegisterUpdSelectedCategoryWidget(cubit: cubit, state: state)
                : const SizedBox.shrink(),
          ),
        ),
        themeMode: mode,
      );

      await expectGolden(tester, "register_upd_selected_category_widget", mode);
    } );
  }
}
