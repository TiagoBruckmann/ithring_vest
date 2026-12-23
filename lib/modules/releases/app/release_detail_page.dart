import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/design_system/widgets/dialog_widget.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_detail_cubit.dart';
import 'package:ithring_vest/modules/releases/app/release_stores_refresher.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_detail_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Detail of a release, opened from the dashboard and from the list. It closes with true when the
/// release was changed or deleted.
class ReleaseDetailPage extends StatelessWidget {
  final ReleaseEntity release;
  const ReleaseDetailPage({ super.key, required this.release });

  void _onState( BuildContext context, ReleaseDetailState state ) {
    if ( state is ReleaseDetailMessageState ) {
      return showError(state.message);
    }

    if ( state is ReleaseDetailDeletedState ) {
      showSuccess("toast.success.release_deleted");
      ReleaseStoresRefresher.refreshAll();
      Session.navigation.pop(object: true);
    }
  }

  Future<void> _edit() async {
    final hasChanged = await Session.navigation.push(ReleasesPath().editRelease, object: release);
    if ( hasChanged == true ) {
      // The release shown here is the old one.
      Session.navigation.pop(object: true);
    }
  }

  Future<void> _confirmDelete( BuildContext context, ReleaseDetailCubit cubit ) async {
    await showCustomDialog(
      showDefaultDialog(
        title: "modal.delete_release.title",
        body: Text(
          FlutterI18n.translate(context, "modal.delete_release.subtitle"),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        confirmFunction: cubit.delete,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return BlocProvider(
      create: ( _ ) => getIt<ReleaseDetailCubit>()..load(release),
      child: BlocConsumer<ReleaseDetailCubit, ReleaseDetailState>(
        listener: _onState,
        buildWhen: ( previous, next ) => next is! ReleaseDetailMessageState && next is! ReleaseDetailDeletedState,
        builder: ( context, state ) {

          final cubit = BlocProvider.of<ReleaseDetailCubit>(context);

          return VerifyConnectionWidget(
            keyAppBar: "pages.releases.detail.app_bar",
            isLoading: state is ReleaseDetailInitialState || state is ReleaseDetailLoadingState || ( state is ReleaseDetailReadyState && state.isDeleting ),
            child: switch ( state ) {
              ReleaseDetailReadyState() => ReleaseDetailWidget(
                state: state,
                onEdit: _edit,
                onDelete: () => _confirmDelete(context, cubit),
              ),
              ReleaseDetailErrorState() => _DetailErrorWidget(onRetry: () => cubit.load(release)),
              _ => const SizedBox.shrink(),
            },
          );

        },
      ),
    );
  }
}

class _DetailErrorWidget extends StatelessWidget {
  final VoidCallback onRetry;
  const _DetailErrorWidget({ required this.onRetry });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [

          Text(
            FlutterI18n.translate(context, "pages.releases.detail.load_error"),
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),

          TextButton(
            onPressed: onRetry,
            child: Text(FlutterI18n.translate(context, "pages.releases.list.retry")),
          ),

        ],
      ),
    );
  }
}
