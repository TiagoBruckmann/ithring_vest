import 'package:flutter/material.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/enums/category_filter_enum.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:ithring_vest/design_system/widgets/category_card_widget.dart';
import 'package:ithring_vest/design_system/widgets/default_icon_button.dart';
import 'package:ithring_vest/design_system/widgets/exit_app_dialog.dart';
import 'package:ithring_vest/design_system/widgets/store_result_listener.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/category_filter_chips_widget.dart';
import 'package:ithring_vest/modules/categories/app/widgets/financial_balance_card_widget.dart';
import 'package:ithring_vest/session.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({ super.key });

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {

  final _categoryMobx = getIt<CategoryMobx>();
  final _userMobx = getIt<UserMobx>();
  final _searchController = TextEditingController();

  CategoryFilterEnum _filter = CategoryFilterEnum.all;
  bool _isSearching = false;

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

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if ( !_isSearching ) {
        _searchController.clear();
      }
    });
  }

  void _showComingSoon() => showInfo("shared.coming_soon");

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return StoreResultListener(
      select: () => _categoryMobx.loadResult,
      child: VerifyConnectionWidget(
        popFunction: () => showExitAppDialog(context),
        canPop: false,
        keyAppBar: "pages.categories.app_bar",
        actionWidgets: [

          IconButton(
            tooltip: FlutterI18n.translate(context, ( _isSearching ) ? "pages.categories.close_search" : "pages.categories.search"),
            onPressed: _toggleSearch,
            icon: Icon(( _isSearching ) ? Icons.close : Icons.search),
          ),

        ],
        bottomNavigationBar: BottomNavigationBarWidget(
          selectedIndex: 4,
        ),
        child: RefreshIndicator(
          onRefresh: () => _categoryMobx.getCategories(forceRefresh: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [

                if ( _isSearching )
                  Padding(
                    padding: const EdgeInsets.only( bottom: 10 ),
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      onChanged: ( _ ) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: FlutterI18n.translate(context, "pages.categories.search"),
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                  ),

                CategoryFilterChipsWidget(
                  selected: _filter,
                  onSelected: ( filter ) => setState(() => _filter = filter),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric( vertical: 12 ),
                  child: Observer(
                    builder: (context) => FinancialBalanceCardWidget(
                      financialBalance: _userMobx.user.financialBalance,
                      onTap: _showComingSoon,
                    ),
                  ),
                ),

                DefaultIconButton(
                  function: () => Session.navigation.push(CategoriesPath().addCategory),
                  text: "pages.categories.new_category",
                ),

                Observer(
                  builder: (context) {

                    if ( !_categoryMobx.isLoaded && _categoryMobx.loadResult is StoreFailure ) {
                      return _CategoriesErrorWidget(
                        onRetry: () => _categoryMobx.getCategories(forceRefresh: true),
                      );
                    }

                    if ( !_categoryMobx.isLoaded ) {
                      return const Padding(
                        padding: EdgeInsets.symmetric( vertical: 24 ),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final categories = _filter.apply(
                      _categoryMobx.categoriesList.toList(),
                      displayName: ( name ) => FlutterI18n.translate(context, name),
                      query: _searchController.text,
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
