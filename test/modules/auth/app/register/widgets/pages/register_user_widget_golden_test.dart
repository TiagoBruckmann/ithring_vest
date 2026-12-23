@Tags( ['golden'] )
library;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../../helpers/modules_test_helpers.dart';
import '../../../../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;
  late RegisterCubit cubit;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp(user: UserEntity.empty());
  } );

  tearDown( () async {
    await cubit.close();
    await env.tearDown();
  } );

  for ( final mode in goldenModes ) {
    testWidgets( 'RegisterUserWidget golden with the form filled (${mode.name})', ( tester ) async {
      cubit = RegisterCubit(env.categoryUseCase, env.authUseCase, env.coinUseCase, env.userUseCase, env.cubitUserMobx);

      await pumpApp(
        tester,
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: BlocBuilder<RegisterCubit, RegisterState>(
              bloc: cubit,
              builder: ( context, state ) => ( state is RegisterCredentialState )
                  ? RegisterUserWidget(cubit: cubit, state: state)
                  : const SizedBox.shrink(),
            ),
          ),
        ),
        themeMode: mode,
      );
      await tester.enterText(find.byType(TextFormField).at(0), "Murtagh Morzansson");
      await tester.enterText(find.byType(TextFormField).at(1), "murtagh@example.com");
      await tester.enterText(find.byType(TextFormField).at(2), "Murtagh2024");
      // Rebuild so the password rules reflect the typed password.
      cubit.selectCoin(( cubit.state as RegisterCredentialState ).defaultCoin);
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      await expectGolden(tester, "register_user_widget", mode);
    } );
  }
}
