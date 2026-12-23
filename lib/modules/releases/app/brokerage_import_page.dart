import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/routes/paths/dash_path.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_cubit.dart';
import 'package:ithring_vest/modules/releases/app/widgets/brokerage_note_review_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/brokerage_password_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/brokerage_pick_file_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Imports the operations of brokerage notes (PDF): chooses the file, asks its password when
/// needed and reviews each note before saving it. Opened over the dashboard or the release form.
class BrokerageImportPage extends StatelessWidget {
  const BrokerageImportPage({ super.key });

  void _onState( BuildContext context, BrokerageImportState state ) {
    if ( state is BrokerageImportMessageState ) {
      return state.isError ? showError(state.message) : showSuccess(state.message);
    }

    if ( state is BrokerageImportFinishedState ) {
      if ( state.importedCount == 0 ) {
        return Session.navigation.pop();
      }

      // The notes changed the balances of the accounts and created releases and assets.
      unawaited(getIt<AccountMobx>().getAccounts(forceRefresh: true));
      unawaited(getIt<ReleaseMobx>().getLastReleases(forceRefresh: true));
      // Opened over the dashboard, the page is not created again to update the financial health.
      // It waits for the accounts requested above.
      unawaited(getIt<UserMobx>().loadUserData());
      Session.navigation.go(DashPath().dashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: ( _ ) => getIt<BrokerageImportCubit>(),
      child: BlocConsumer<BrokerageImportCubit, BrokerageImportState>(
        listener: _onState,
        buildWhen: ( previous, next ) => next is! BrokerageImportMessageState,
        builder: ( context, state ) {

          final cubit = BlocProvider.of<BrokerageImportCubit>(context);
          final review = ( state is BrokerageImportReviewState ) ? state : null;

          return VerifyConnectionWidget(
            keyAppBar: "pages.brokerage_import.app_bar",
            isLoading: state is BrokerageImportLoadingState || ( review?.isSaving ?? false ),
            child: switch ( state ) {
              BrokerageImportPasswordState() => BrokeragePasswordWidget(
                isWrong: state.isWrong,
                onSubmit: cubit.submitPassword,
                onCancel: cubit.restart,
              ),
              BrokerageImportReviewState() => BrokerageNoteReviewWidget(cubit: cubit, state: state),
              BrokerageImportLoadingState() => const SizedBox.shrink(),
              _ => BrokeragePickFileWidget(onPick: cubit.pickFile),
            },
          );

        },
      ),
    );
  }
}
