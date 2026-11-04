import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_account_widget.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_credit_card_widget.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_upd_selected_category_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_category_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_widget.dart';
import 'package:ithring_vest/modules/dashboard/routes/dash_path.dart';
import 'package:ithring_vest/session.dart';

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

          if ( state is RegisterAccountsState ) {
            accountMobx.setAccountData(isRegisterUser: true);
            return;
          }

          if ( state is RegisterCardState ) {
            cardMobx.setCardData();
            return;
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
                  RegisterAccountsState() => RegisterAccountWidget(isRegister: true, onSaved: cubit.onAccountCreated),
                  RegisterCardState() => RegisterCreditCardWidget(isRegister: true, onSaved: cubit.onCardCreated, onSkip: cubit.skipCreditCard),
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
