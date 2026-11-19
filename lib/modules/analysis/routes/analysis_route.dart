import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/routes/paths/analysis_path.dart';
import 'package:ithring_vest/modules/analysis/app/analysis_page.dart';

class AnalysisRoute {
  static final _paths = AnalysisPath();
  static AnalysisRoute? _instance;

  static AnalysisRoute getInstance() => _instance ??= AnalysisRoute();

  final List<RouteBase> routes = [
    GoRoute(
      path: _paths.analysis,
      builder: ( context, state ) => const AnalysisPage(),
    ),
  ];
}
