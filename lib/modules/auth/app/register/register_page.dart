import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_account_widget.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_credit_card_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_upd_selected_category_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_category_widget.dart';
import 'package:ithring_vest/modules/auth/app/register/widgets/pages/register_user_widget.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (create) => getIt<RegisterCubit>(),
      child: BlocBuilder<RegisterCubit, RegisterState>(
        builder: ( builder, state ) {

          final cubit = BlocProvider.of<RegisterCubit>(builder);
          final accountMobx = getIt<AccountMobx>();
          accountMobx.setAccountData(isRegisterUser: true);
          final cardMobx = getIt<CardMobx>();
          cardMobx.setCardData();

          return Observer(
            builder: (context) {

              return VerifyConnectionWidget(
                isLoading: state is RegisterLoadingState || cardMobx.isLoading || accountMobx.isLoading,
                keyAppBar: "pages.login.register.app_bar",
                child: ( state is RegisterCredentialState )
                ? RegisterUserWidget(cubit: cubit, state: state)
                : ( state is RegisterCategoriesState )
                ? RegisterUserCategoryWidget(cubit: cubit, state: state)
                : ( state is RegisterCategoriesSelectedState )
                ? RegisterUpdSelectedCategoryWidget(cubit: cubit, state: state)
                : ( state is RegisterAccountsState )
                ? RegisterAccountWidget(isRegister: true)
                : ( state is RegisterCardState )
                ? RegisterCreditCardWidget(isRegister: true)
                : Container(),

              );

            }
          );
        },
      ),
    );
  }
}
