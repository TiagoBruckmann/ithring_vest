import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/design_system/widgets/release_tile_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Releases grouped by local day (a header per day), in the order received (most recent first).
/// Asks for the next page ([onLoadMore]) when the end of the list is near, including when the
/// loaded releases do not fill the screen. A next page that failed is asked again only by the
/// retry button at the end ([onRetry]).
class ReleaseDayListWidget extends StatefulWidget {
  final List<ReleaseEntity> releases;
  final bool isHidden;
  final bool isLoadingMore;
  final bool loadMoreFailed;
  final VoidCallback onLoadMore;
  final VoidCallback onRetry;
  final ValueChanged<ReleaseEntity> onOpen;
  final Future<void> Function() onRefresh;
  const ReleaseDayListWidget({
    super.key,
    required this.releases,
    required this.isHidden,
    required this.isLoadingMore,
    required this.loadMoreFailed,
    required this.onLoadMore,
    required this.onRetry,
    required this.onOpen,
    required this.onRefresh,
  });

  /// Distance (in logical pixels) from the end of the list that loads the next page.
  static const double loadMoreThreshold = 120;

  /// Splits the releases into days, keeping their order. A day is the local date of the release.
  static List<( DateTime day, List<ReleaseEntity> releases )> groupByDay( List<ReleaseEntity> releases ) {
    final groups = <( DateTime, List<ReleaseEntity> )>[];
    for ( final release in releases ) {
      final local = release.date.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      if ( groups.isNotEmpty && groups.last.$1 == day ) {
        groups.last.$2.add(release);
        continue;
      }

      groups.add(( day, [release] ));
    }

    return groups;
  }

  @override
  State<ReleaseDayListWidget> createState() => _ReleaseDayListWidgetState();
}

class _ReleaseDayListWidgetState extends State<ReleaseDayListWidget> {

  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_checkEnd);
    _checkEndAfterLayout();
  }

  @override
  void didUpdateWidget( ReleaseDayListWidget oldWidget ) {
    super.didUpdateWidget(oldWidget);
    _checkEndAfterLayout();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// A page that does not fill the screen cannot be scrolled: checks again after the layout.
  void _checkEndAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback(( _ ) {
      if ( mounted ) {
        _checkEnd();
      }
    });
  }

  void _checkEnd() {
    if ( widget.isLoadingMore || widget.loadMoreFailed || !_controller.hasClients ) {
      return;
    }

    if ( _controller.position.extentAfter < ReleaseDayListWidget.loadMoreThreshold ) {
      widget.onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {

    final groups = ReleaseDayListWidget.groupByDay(widget.releases);

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        controller: _controller,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [

          for ( final ( day, releases ) in groups ) ...[

            _DayHeader(day: day),

            for ( final release in releases )
              ReleaseTileWidget(
                release: release,
                isHidden: widget.isHidden,
                showDate: false,
                onTap: () => widget.onOpen(release),
              ),

          ],

          if ( widget.isLoadingMore )
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            ),

          if ( widget.loadMoreFailed )
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: TextButton(
                  onPressed: widget.onRetry,
                  child: Text(FlutterI18n.translate(context, "pages.releases.list.retry")),
                ),
              ),
            ),

        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  final DateTime day;
  const _DayHeader({ required this.day });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final label = FlutterI18n.translate(
      context,
      "pages.releases.list.day",
      translationParams: {
        "day": day.day.toString().padLeft(2, "0"),
        "month": day.month.toString().padLeft(2, "0"),
      },
    );

    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only( top: 16, bottom: 4 ),
        child: Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
