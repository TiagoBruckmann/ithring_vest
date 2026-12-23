import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_list_cubit.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_day_list_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_month_selector_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Every release of a budget month, grouped by day and loaded 15 at a time ("see all" of the
/// dashboard). Opens with the values hidden when they were hidden in the dashboard.
class ReleasesPage extends StatefulWidget {
  final bool isHidden;
  const ReleasesPage({ super.key, this.isHidden = false });

  @override
  State<ReleasesPage> createState() => _ReleasesPageState();
}

class _ReleasesPageState extends State<ReleasesPage> {

  late bool _isHidden = widget.isHidden;

  void _onState( BuildContext context, ReleaseListState state ) {
    if ( state is ReleaseListMessageState ) {
      showError(state.message);
    }
  }

  @override
  Widget build(BuildContext context) {

    return BlocProvider(
      create: ( _ ) => getIt<ReleaseListCubit>()..load(),
      child: BlocConsumer<ReleaseListCubit, ReleaseListState>(
        listener: _onState,
        buildWhen: ( previous, next ) => next is! ReleaseListMessageState,
        builder: ( context, state ) {

          final cubit = BlocProvider.of<ReleaseListCubit>(context);

          return VerifyConnectionWidget(
            keyAppBar: "pages.releases.list.app_bar",
            actionWidgets: [

              IconButton(
                tooltip: FlutterI18n.translate(context, ( _isHidden ) ? "pages.dashboard.show_values" : "pages.dashboard.hide_values"),
                onPressed: () => setState(() => _isHidden = !_isHidden),
                icon: Icon(( _isHidden ) ? Icons.visibility_off_outlined : Icons.remove_red_eye_outlined),
              ),

            ],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [

                if ( state is ReleaseListMonthState )
                  ReleaseMonthSelectorWidget(
                    month: state.month,
                    isCurrentMonth: state.isCurrentMonth,
                    onPrevious: cubit.previousMonth,
                    onNext: cubit.nextMonth,
                  ),

                Expanded(
                  child: _ReleasesBody(state: state, cubit: cubit, isHidden: _isHidden),
                ),

              ],
            ),
          );

        },
      ),
    );
  }
}

class _ReleasesBody extends StatelessWidget {
  final ReleaseListState state;
  final ReleaseListCubit cubit;
  final bool isHidden;
  const _ReleasesBody({ required this.state, required this.cubit, required this.isHidden });

  /// The detail returns true when the release was changed or deleted.
  Future<void> _open( ReleaseEntity release ) async {
    final hasChanged = await Session.navigation.push(ReleasesPath().releaseDetail, object: release);
    if ( hasChanged == true ) {
      await cubit.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final state = this.state;

    if ( state is ReleaseListErrorState ) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [

            Text(
              FlutterI18n.translate(context, "pages.releases.list.load_error"),
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),

            TextButton(
              onPressed: cubit.refresh,
              child: Text(FlutterI18n.translate(context, "pages.releases.list.retry")),
            ),

          ],
        ),
      );
    }

    if ( state is! ReleaseListSuccessState ) {
      return const Center(child: CircularProgressIndicator());
    }

    if ( state.releases.isEmpty ) {
      // Scrollable, so the pull to refresh also works on an empty month.
      return RefreshIndicator(
        onRefresh: cubit.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [

            Padding(
              padding: const EdgeInsets.only( top: 32 ),
              child: Text(
                FlutterI18n.translate(context, "pages.releases.list.empty"),
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),

          ],
        ),
      );
    }

    return ReleaseDayListWidget(
      releases: state.releases,
      isHidden: isHidden,
      isLoadingMore: state.isLoadingMore,
      loadMoreFailed: state.loadMoreFailed,
      onLoadMore: cubit.loadMore,
      onRetry: cubit.retryLoadMore,
      onOpen: _open,
      onRefresh: cubit.refresh,
    );
  }
}
