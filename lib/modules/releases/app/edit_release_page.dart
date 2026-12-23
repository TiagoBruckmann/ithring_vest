import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_cubit.dart';
import 'package:ithring_vest/modules/releases/app/release_stores_refresher.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_form_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Edits a registered expense, revenue or transfer, in the same form that registers it. It closes
/// with true when the release was changed.
class EditReleasePage extends StatelessWidget {
  final ReleaseEntity release;
  const EditReleasePage({ super.key, required this.release });

  void _onState( BuildContext context, ReleaseFormState state ) {
    if ( state is ReleaseFormErrorState ) {
      return showError(state.message);
    }

    if ( state is ReleaseFormUnavailableState ) {
      showError(state.message);
      return Session.navigation.pop();
    }

    if ( state is ReleaseFormSuccessState ) {
      showSuccess(state.message);
      ReleaseStoresRefresher.refreshAll();
      Session.navigation.pop(object: true);
    }
  }

  @override
  Widget build(BuildContext context) {

    final now = getIt<AppClock>().now();
    final today = DateTime(now.year, now.month, now.day);

    return BlocProvider(
      create: ( _ ) => getIt<ReleaseFormCubit>()..loadEdition(release, quotes: getIt<QuoteMobx>().snapshot),
      child: BlocConsumer<ReleaseFormCubit, ReleaseFormState>(
        listener: _onState,
        buildWhen: ( previous, next ) => next is! ReleaseFormErrorState,
        builder: ( context, state ) {

          final cubit = BlocProvider.of<ReleaseFormCubit>(context);

          return VerifyConnectionWidget(
            keyAppBar: "pages.releases.edit_titles.${release.type.key}",
            isLoading: state is! ReleaseFormReadyState || state.isSaving,
            child: ( state is ReleaseFormReadyState )
              ? ReleaseFormWidget(cubit: cubit, state: state, today: today)
              : const SizedBox.shrink(),
          );

        },
      ),
    );
  }
}
