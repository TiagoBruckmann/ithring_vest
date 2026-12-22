import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/routes/paths/settings_path.dart';
import 'package:ithring_vest/modules/settings/app/release_notes_page.dart';
import 'package:ithring_vest/modules/settings/app/settings_page.dart';

class SettingsRoute {
  static final _paths = SettingsPath();
  static SettingsRoute? _instance;

  static SettingsRoute getInstance() => _instance ??= SettingsRoute();

  final List<RouteBase> routes = [
    GoRoute(
      path: _paths.settings,
      builder: ( context, state ) => const SettingsPage(),
    ),
    GoRoute(
      path: _paths.releaseNotes,
      builder: ( context, state ) => const ReleaseNotesPage(),
    ),
  ];
}
