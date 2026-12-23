import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/enums/category_filter_enum.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/routes/paths/analysis_path.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:ithring_vest/design_system/widgets/category_card_widget.dart';
import 'package:ithring_vest/design_system/widgets/default_icon_button.dart';
import 'package:ithring_vest/design_system/widgets/exit_app_dialog.dart';
import 'package:ithring_vest/design_system/widgets/store_result_listener.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/category_filter_chips_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/financial_balance_card_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goals_tab_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/planning_tabs_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// "Planejamento" tab of the bottom bar: the monthly categories (budget) and the financial goals.
class CategoriesPage extends StatefulWidget {
  final int initialTab;
  const CategoriesPage({ super.key, this.initialTab = categoriesTabIndex });

  static const int categoriesTabIndex = 0;
  static const int goalsTabIndex = 1;

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {

  final _categoryMobx = getIt<CategoryMobx>();
  final _searchController = TextEditingController();

  late int _tab = widget.initialTab.clamp(CategoriesPage.categoriesTabIndex, CategoriesPage.goalsTabIndex);

  CategoryFilterEnum _filter = CategoryFilterEnum.all;
  bool _isSearching = false;

  bool get _isCategoriesTab => _tab == CategoriesPage.categoriesTabIndex;

  @override
  void initState() {
    super.initState();
    _categoryMobx.getCategories();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// The search belongs to the categories tab: it is closed when leaving it.
  void _selectTab( int tab ) {
    setState(() {
      _tab = tab;
      if ( !_isCategoriesTab && _isSearching ) {
        _isSearching = false;
        _searchController.clear();
      }
    });
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if ( !_isSearching ) {
        _searchController.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {

    return StoreResultListener(
      select: () => _categoryMobx.loadResult,
      child: VerifyConnectionWidget(
        popFunction: () => showExitAppDialog(context),
        canPop: false,
        keyAppBar: "pages.planning.app_bar",
        actionWidgets: [

          if ( _isCategoriesTab )
            IconButton(
              tooltip: FlutterI18n.translate(context, ( _isSearching ) ? "pages.categories.close_search" : "pages.categories.search"),
              onPressed: _toggleSearch,
              icon: Icon(( _isSearching ) ? Icons.close : Icons.search),
            ),

        ],
        bottomNavigationBar: BottomNavigationBarWidget(
          selectedIndex: 4,
        ),
        child: Column(
          children: [

            PlanningTabsWidget(
              selected: _tab,
              onSelected: _selectTab,
            ),

            const SizedBox(height: 12),

            Expanded(
              child: ( _isCategoriesTab )
                ? _CategoriesTabWidget(
                    categoryMobx: _categoryMobx,
                    isSearching: _isSearching,
                    searchController: _searchController,
                    filter: _filter,
                    onSearchChanged: () => setState(() {}),
                    onFilterSelected: ( filter ) => setState(() => _filter = filter),
                  )
                : const GoalsTabWidget(),
            ),

          ],
        ),
      ),
    );
  }
}

/// "Categorias" tab: filters, search, the strategy card and the categories of the month.
class _CategoriesTabWidget extends StatelessWidget {
  final CategoryMobx categoryMobx;
  final bool isSearching;
  final TextEditingController searchController;
  final CategoryFilterEnum filter;
  final VoidCallback onSearchChanged;
  final ValueChanged<CategoryFilterEnum> onFilterSelected;
  const _CategoriesTabWidget({
    required this.categoryMobx,
    required this.isSearching,
    required this.searchController,
    required this.filter,
    required this.onSearchChanged,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final userMobx = getIt<UserMobx>();

    return RefreshIndicator(
      onRefresh: () => categoryMobx.getCategories(forceRefresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            if ( isSearching )
              Padding(
                padding: const EdgeInsets.only( bottom: 10 ),
                child: TextField(
                  controller: searchController,
                  autofocus: true,
                  onChanged: ( _ ) => onSearchChanged(),
                  decoration: InputDecoration(
                    hintText: FlutterI18n.translate(context, "pages.categories.search"),
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ),

            CategoryFilterChipsWidget(
              selected: filter,
              onSelected: onFilterSelected,
            ),

            Padding(
              padding: const EdgeInsets.symmetric( vertical: 12 ),
              child: Observer(
                builder: (context) => FinancialBalanceCardWidget(
                  financialBalance: userMobx.user.financialBalance,
                  onTap: () => Session.navigation.push(AnalysisPath().financialStrategy),
                ),
              ),
            ),

            DefaultIconButton(
              function: () => Session.navigation.push(CategoriesPath().addCategory),
              text: "pages.categories.new_category",
            ),

            Observer(
              builder: (context) {

                if ( !categoryMobx.isLoaded && categoryMobx.loadResult is StoreFailure ) {
                  return _CategoriesErrorWidget(
                    onRetry: () => categoryMobx.getCategories(forceRefresh: true),
                  );
                }

                if ( !categoryMobx.isLoaded ) {
                  return const Padding(
                    padding: EdgeInsets.symmetric( vertical: 24 ),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final categories = filter.apply(
                  categoryMobx.categoriesList.toList(),
                  displayName: ( name ) => FlutterI18n.translate(context, name),
                  query: searchController.text,
                );

                if ( categories.isEmpty ) {
                  return Padding(
                    padding: const EdgeInsets.symmetric( vertical: 24 ),
                    child: Text(
                      FlutterI18n.translate(context, "pages.categories.empty"),
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                return Column(
                  children: [

                    for ( final category in categories )
                      CategoryCardWidget(
                        category: category,
                        onTap: () => Session.navigation.push(CategoriesPath().addCategory, object: category),
                      ),

                  ],
                );

              },
            ),

          ],
        ),
      ),
    );
  }
}

class _CategoriesErrorWidget extends StatelessWidget {
  final VoidCallback onRetry;
  const _CategoriesErrorWidget({ required this.onRetry });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric( vertical: 24 ),
      child: Column(
        spacing: 8,
        children: [

          Text(
            FlutterI18n.translate(context, "pages.categories.load_error"),
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),

          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(
              FlutterI18n.translate(context, "pages.categories.retry"),
            ),
          ),

        ],
      ),
    );
  }
}
