import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/core/routes/paths/dash_path.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:ithring_vest/design_system/widgets/exit_app_dialog.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_cubit.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_form_widget.dart';
import 'package:ithring_vest/session.dart';

/// Registers an expense, a revenue, a transfer or an investment.
class CreateReleasePage extends StatelessWidget {
  final ReleaseTypeEnum initialType;
  const CreateReleasePage({ super.key, this.initialType = ReleaseTypeEnum.expense });

  void _onState( BuildContext context, ReleaseFormState state ) {
    if ( state is ReleaseFormErrorState ) {
      return showError(state.message);
    }

    if ( state is ReleaseFormSuccessState ) {
      showSuccess(state.message);
      // The release changed the balances of accounts, cards and categories.
      unawaited(getIt<AccountMobx>().getAccounts(forceRefresh: true));
      unawaited(getIt<CardMobx>().getCards(forceRefresh: true));
      unawaited(getIt<CategoryMobx>().getCategories(forceRefresh: true));
      unawaited(getIt<ReleaseMobx>().getLastReleases(forceRefresh: true));
      // The page is a bottom bar tab: the dashboard shows the new release in the last transactions.
      Session.navigation.go(DashPath().dashboard);
    }
  }

  @override
  Widget build(BuildContext context) {

    final now = getIt<AppClock>().now();
    final today = DateTime(now.year, now.month, now.day);

    return BlocProvider(
      // The quotations of the moment convert the value of a category in another currency.
      create: ( _ ) => getIt<ReleaseFormCubit>()..load(type: initialType, quotes: getIt<QuoteMobx>().snapshot),
      child: BlocConsumer<ReleaseFormCubit, ReleaseFormState>(
        listener: _onState,
        buildWhen: ( previous, next ) => next is! ReleaseFormErrorState,
        builder: ( context, state ) {

          final cubit = BlocProvider.of<ReleaseFormCubit>(context);
          final type = ( state is ReleaseFormReadyState ) ? state.type : initialType;
          final isSaving = state is ReleaseFormReadyState && state.isSaving;

          return VerifyConnectionWidget(
            popFunction: () => showExitAppDialog(context),
            canPop: false,
            isLoading: state is! ReleaseFormReadyState || isSaving,
            keyAppBar: "pages.releases.titles.${type.name}",
            bottomNavigationBar: const BottomNavigationBarWidget(
              selectedIndex: 2,
            ),
            child: ( state is ReleaseFormReadyState )
              ? ReleaseFormWidget(cubit: cubit, state: state, today: today)
              : const SizedBox.shrink(),
          );

        },
      ),
    );
  }
}
