import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/modules/categories/app/categories_page.dart';

class CategoriesRoute {
  static final _paths = CategoriesPath();
  static CategoriesRoute? _instance;

  static CategoriesRoute getInstance() => _instance ??= CategoriesRoute();

  final List<RouteBase> routes = [
    GoRoute(
      path: _paths.categories,
      builder: ( context, state ) => const CategoriesPage(),
    ),
  ];
}
