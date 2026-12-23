import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/modules/releases/app/brokerage_import_page.dart';
import 'package:ithring_vest/modules/releases/app/create_release_page.dart';
import 'package:ithring_vest/modules/releases/app/edit_release_page.dart';
import 'package:ithring_vest/modules/releases/app/release_detail_page.dart';
import 'package:ithring_vest/modules/releases/app/releases_page.dart';

class ReleasesRoute {
  static final _paths = ReleasesPath();
  static ReleasesRoute? _instance;

  static ReleasesRoute getInstance() => _instance ??= ReleasesRoute();

  final List<RouteBase> routes = [
    GoRoute(
      path: _paths.createRelease,
      // The extra may open the page in another tab; the expense is the default.
      builder: ( context, state ) => CreateReleasePage(
        initialType: ( state.extra is ReleaseTypeEnum ) ? state.extra as ReleaseTypeEnum : ReleaseTypeEnum.expense,
      ),
    ),
    GoRoute(
      path: _paths.releases,
      // The extra keeps the values hidden when they were hidden in the dashboard.
      builder: ( context, state ) => ReleasesPage(
        isHidden: state.extra == true,
      ),
    ),
    GoRoute(
      path: _paths.releaseDetail,
      builder: ( context, state ) => ReleaseDetailPage(release: state.extra as ReleaseEntity),
    ),
    GoRoute(
      path: _paths.editRelease,
      builder: ( context, state ) => EditReleasePage(release: state.extra as ReleaseEntity),
    ),
    GoRoute(
      path: _paths.importBrokerageNote,
      builder: ( context, state ) => const BrokerageImportPage(),
    ),
  ];
}
