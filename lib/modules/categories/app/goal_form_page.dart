import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/goals/goal_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/design_system/widgets/dialog_widget.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/categories/app/cubit/goal_form_cubit.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goal_form_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Creates a goal ([goal] null) or edits [goal].
class GoalFormPage extends StatelessWidget {
  final GoalEntity? goal;
  const GoalFormPage({ super.key, this.goal });

  Future<void> _confirmDelete( BuildContext context, GoalFormCubit cubit ) async {
    await showCustomDialog(
      showDefaultDialog(
        title: "modal.delete_goal.title",
        body: Text(
          FlutterI18n.translate(context, "modal.delete_goal.subtitle"),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        confirmFunction: cubit.delete,
      ),
    );
  }

  void _onState( BuildContext context, GoalFormState state ) {
    if ( state is GoalFormErrorState ) {
      return showError(state.message);
    }

    if ( state is GoalFormSuccessState ) {
      showSuccess(state.message);
      // The goals change the financial health: the list and the score are refreshed.
      unawaited(_refresh());
      Session.navigation.pop();
    }
  }

  Future<void> _refresh() async {
    await getIt<GoalMobx>().getGoals(forceRefresh: true);
    final userMobx = getIt<UserMobx>();
    await userMobx.loadUserData();
  }

  @override
  Widget build(BuildContext context) {

    final current = goal;
    final accounts = getIt<AccountMobx>().allAccounts;

    return BlocProvider(
      create: ( _ ) => getIt<GoalFormCubit>()..load(accounts: accounts, goal: current),
      child: BlocConsumer<GoalFormCubit, GoalFormState>(
        listener: _onState,
        buildWhen: ( previous, next ) => next is! GoalFormErrorState,
        builder: ( context, state ) {

          final cubit = BlocProvider.of<GoalFormCubit>(context);
          final isSaving = state is GoalFormReadyState && state.isSaving;

          return VerifyConnectionWidget(
            isLoading: state is! GoalFormReadyState || isSaving,
            keyAppBar: "pages.goals.form.${( current == null ) ? "create_title" : "update_title"}",
            actionWidgets: [

              if ( current != null )
                IconButton(
                  tooltip: FlutterI18n.translate(context, "modal.delete_goal.title"),
                  onPressed: () => _confirmDelete(context, cubit),
                  icon: const Icon(Icons.delete_outline),
                ),

            ],
            child: ( state is GoalFormReadyState )
              ? GoalFormWidget(cubit: cubit, state: state, today: getIt<AppClock>().now())
              : const SizedBox.shrink(),
          );

        },
      ),
    );
  }
}
