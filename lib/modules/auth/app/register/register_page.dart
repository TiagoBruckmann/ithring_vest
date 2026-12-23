import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/routes/paths/dash_path.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_account_widget.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_credit_card_widget.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_upd_selected_category_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_category_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {

    final accountMobx = getIt<AccountMobx>();
    final cardMobx = getIt<CardMobx>();

    return BlocProvider(
      create: (create) => getIt<RegisterCubit>(),
      child: BlocConsumer<RegisterCubit, RegisterState>(
        listener: ( context, state ) {
          if ( state is RegisterMessageState ) {
            return ( state.isError ) ? showError(state.message) : showSuccess(state.message);
          }

          if ( state is RegisterFinishedState ) {
            Session.navigation.go(DashPath().dashboard);
          }
        },
        buildWhen: ( previous, current ) => current is! RegisterMessageState,
        builder: ( builder, state ) {

          final cubit = BlocProvider.of<RegisterCubit>(builder);

          return Observer(
            builder: (context) {

              return VerifyConnectionWidget(
                isLoading: state is RegisterLoadingState || state is RegisterFinishedState || cardMobx.isLoading || accountMobx.isLoading,
                keyAppBar: "pages.login.register.app_bar",
                child: switch ( state ) {
                  RegisterCredentialState() => RegisterUserWidget(cubit: cubit, state: state),
                  RegisterCategoriesState() => RegisterUserCategoryWidget(cubit: cubit, state: state),
                  RegisterCategoriesSelectedState() => RegisterUpdSelectedCategoryWidget(cubit: cubit, state: state),
                  // The step data is loaded when the step is mounted, not in the listener: when the app is
                  // reopened mid-register the cubit emits the step state in its constructor, before the
                  // listener subscribes, so a listener-based load would never run.
                  // Distinct keys: both steps are a _LoadOnMount, so without them the state (and the
                  // already finished load) would be reused when going from the account to the card step.
                  RegisterAccountsState() => _LoadOnMount(
                    key: const ValueKey("register_accounts_step"),
                    onMount: () => accountMobx.setAccountData(isRegisterUser: true),
                    child: RegisterAccountWidget(isRegister: true, onSaved: cubit.onAccountCreated),
                  ),
                  RegisterCardState() => _LoadOnMount(
                    key: const ValueKey("register_card_step"),
                    onMount: cardMobx.setCardData,
                    child: RegisterCreditCardWidget(isRegister: true, onSaved: cubit.onCardCreated, onSkip: cubit.skipCreditCard),
                  ),
                  _ => const SizedBox.shrink(),
                },
              );

            }
          );
        },
      ),
    );
  }
}

/// Runs [onMount] once when the register step is shown and builds [child] only after it completes,
/// because the step forms read some store values only once (e.g. the card account `initialValue`).
class _LoadOnMount extends StatefulWidget {
  const _LoadOnMount({ super.key, required this.onMount, required this.child });

  final Future<void> Function() onMount;
  final Widget child;

  @override
  State<_LoadOnMount> createState() => _LoadOnMountState();
}

class _LoadOnMountState extends State<_LoadOnMount> {

  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    await widget.onMount();
    if ( !mounted ) {
      return;
    }

    setState(() => _isReady = true);
  }

  @override
  Widget build(BuildContext context) {
    if ( !_isReady ) {
      return const Center(child: CircularProgressIndicator());
    }

    return widget.child;
  }
}
