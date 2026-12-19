import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/modules/categories/app/categories_page.dart';
import 'package:ithring_vest/modules/categories/app/create_upd_category_page.dart';
import 'package:ithring_vest/modules/categories/app/goal_form_page.dart';

class CategoriesRoute {
  static final _paths = CategoriesPath();
  static CategoriesRoute? _instance;

  static CategoriesRoute getInstance() => _instance ??= CategoriesRoute();

  final List<RouteBase> routes = [
    GoRoute(
      path: _paths.categories,
      builder: ( context, state ) => CategoriesPage(
        initialTab: ( state.uri.queryParameters[_paths.tabParameter] == _paths.goalsTab )
          ? CategoriesPage.goalsTabIndex
          : CategoriesPage.categoriesTabIndex,
      ),
    ),
    GoRoute(
      path: _paths.addCategory,
      builder: ( context, state ) => CreateUpdCategoryPage(
        category: state.extra as CategoryEntity?,
      ),
    ),
    GoRoute(
      path: _paths.goalForm,
      builder: ( context, state ) {
        final extra = state.extra;
        return GoalFormPage(goal: ( extra is GoalEntity ) ? extra : null);
      },
    ),
  ];
}
