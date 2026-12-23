import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/design_system/widgets/release_tile_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// "Last transactions" of the dashboard: loading, empty, failure and the list.
class LastReleasesWidget extends StatelessWidget {
  final ReleaseMobx releaseMobx;
  final bool isHidden;
  const LastReleasesWidget({ super.key, required this.releaseMobx, this.isHidden = false });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Observer(
      builder: ( context ) {

        if ( releaseMobx.loadResult != null ) {
          return Text(
            FlutterI18n.translate(context, "pages.dashboard.releases_not_loaded"),
            style: theme.textTheme.bodyMedium,
          );
        }

        if ( !releaseMobx.isLoaded ) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final releases = releaseMobx.lastReleases;
        if ( releases.isEmpty ) {
          return Text(
            FlutterI18n.translate(context, "pages.dashboard.no_releases"),
            style: theme.textTheme.bodyMedium,
          );
        }

        return Column(
          children: [

            for ( final release in releases )
              ReleaseTileWidget(
                release: release,
                isHidden: isHidden,
                onTap: () => Session.navigation.push(ReleasesPath().releaseDetail, object: release),
              ),

          ],
        );

      },
    );
  }
}
