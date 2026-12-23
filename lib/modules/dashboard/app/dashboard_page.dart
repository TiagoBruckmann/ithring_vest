import 'dart:async';

import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/enums/monthly_flow_type_enum.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/core/routes/paths/settings_path.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:ithring_vest/design_system/widgets/exit_app_dialog.dart';
import 'package:ithring_vest/design_system/widgets/financial_score_widget.dart';
import 'package:ithring_vest/design_system/widgets/quote_status_widget.dart';
import 'package:ithring_vest/design_system/widgets/store_result_listener.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/dashboard/app/widgets/import_note_card_widget.dart';
import 'package:ithring_vest/modules/dashboard/app/widgets/last_releases_widget.dart';
import 'package:ithring_vest/modules/dashboard/app/widgets/monthly_flow_card_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {

  final _categoryMobx = getIt<CategoryMobx>();
  final _accountMobx = getIt<AccountMobx>();
  final _userMobx = getIt<UserMobx>();
  final _releaseMobx = getIt<ReleaseMobx>();
  final _quoteMobx = getIt<QuoteMobx>();

  static const String _hiddenValue = "••••••";
  bool _hideValues = false;

  @override
  void initState() {
    super.initState();
    _userMobx.loadUserData();
  }

  String _value( String value ) => _hideValues ? _hiddenValue : value;

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return StoreResultListener(
      select: () => _accountMobx.loadResult,
        child: StoreResultListener(
          select: () => _categoryMobx.loadResult,
          child: Observer(
            builder: (context) {

              final patrimony = _accountMobx.patrimony;
              final mainPatrimony = patrimony.isNotEmpty ? patrimony.first : null;
              final otherPatrimony = patrimony.skip(1).toList();
              final defaultAccount = _accountMobx.defaultAccount;

              return VerifyConnectionWidget(
                popFunction: () => showExitAppDialog(context),
                canPop: false,
                keyAppBar: "pages.dashboard.greetings.${_userMobx.greeting}",
                secondaryKeyAppBar: "${_userMobx.user.name}!",
                onTitleTap: () => unawaited(Session.navigation.push(SettingsPath().settings)),
                bottomNavigationBar: BottomNavigationBarWidget(),
                child: RefreshIndicator(
                  onRefresh: () => _userMobx.loadUserData(forceRefresh: true),
                  child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Container(
                        padding: const EdgeInsets.fromLTRB(15, 0, 15, 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          gradient: LinearGradient(
                            begin: AlignmentGeometry.topLeft,
                            end: AlignmentGeometry.bottomCenter,
                            colors: [
                              theme.colorScheme.secondary,
                              theme.snackBarTheme.backgroundColor ?? theme.colorScheme.surface,
                            ],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [

                                Text(
                                  FlutterI18n.translate(context, "pages.dashboard.total_patrimony"),
                                  style: theme.textTheme.titleSmall,
                                ),

                                IconButton(
                                  tooltip: FlutterI18n.translate(context, _hideValues ? "pages.dashboard.show_values" : "pages.dashboard.hide_values"),
                                  onPressed: () => setState(() => _hideValues = !_hideValues),
                                  icon: Icon(
                                    _hideValues ? Icons.visibility_off_outlined : Icons.remove_red_eye_outlined,
                                    color: theme.colorScheme.onPrimary,
                                  ),
                                ),

                              ],
                            ),

                            Semantics(
                              label: FlutterI18n.translate(context, "pages.dashboard.total_patrimony"),
                              child: Text(
                                _value(mainPatrimony?.formattedAmount ?? Session.coinFormatter.intToCoin(0)),
                                style: theme.textTheme.headlineMedium,
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.only( top: 2 ),
                              child: QuoteStatusWidget(
                                updatedAt: _quoteMobx.updatedAt,
                                hasFailed: _quoteMobx.hasFailed,
                                style: theme.textTheme.labelSmall,
                              ),
                            ),

                            // Currencies without quotation are shown apart, not converted.
                            if ( otherPatrimony.isNotEmpty )
                              Padding(
                                padding: const EdgeInsets.only( top: 4 ),
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    spacing: 12,
                                    children: [

                                      for ( final item in otherPatrimony )
                                        Text(
                                          "${item.coinAcronym}: ${_value(item.formattedAmount)}",
                                          style: theme.textTheme.labelLarge,
                                        ),

                                    ],
                                  ),
                                ),
                              ),

                            Divider(
                              height: 20,
                              thickness: 0.5,
                              color: theme.colorScheme.onSurface,
                            ),

                            Text(
                              FlutterI18n.translate(context, "pages.dashboard.main_account"),
                              style: theme.textTheme.titleSmall,
                            ),

                            Padding(
                              padding: const EdgeInsets.only( top: 5 ),
                              child: Text(
                                _value(defaultAccount?.displayAmount ?? Session.coinFormatter.intToCoin(0)),
                                style: theme.textTheme.titleLarge,
                              ),
                            ),

                          ],
                        ),
                      ),

                      const Padding(
                        padding: EdgeInsets.symmetric( vertical: 10 ),
                        child: FinancialScoreWidget(),
                      ),

                      const Padding(
                        padding: EdgeInsets.only( bottom: 10 ),
                        child: ImportNoteCardWidget(),
                      ),

                      Padding(
                        padding: const EdgeInsets.only( top: 5, bottom: 5 ),
                        child: Text(
                          FlutterI18n.translate(context, "pages.dashboard.monthly_flow"),
                          style: theme.textTheme.titleMedium?.apply(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),

                      Row(
                        spacing: 10,
                        children: [

                          Expanded(
                            child: MonthlyFlowCardWidget(
                              title: "shared.revenues",
                              amount: _categoryMobx.revenueAmount,
                              isHidden: _hideValues,
                              monthlyFlowTypeEnum: MonthlyFlowTypeEnum.revenues,
                            ),
                          ),

                          Expanded(
                            child: MonthlyFlowCardWidget(
                              title: "shared.expenses",
                              amount: _categoryMobx.expenseAmount,
                              isHidden: _hideValues,
                              monthlyFlowTypeEnum: MonthlyFlowTypeEnum.expenses,
                            ),
                          ),

                        ],
                      ),

                      Padding(
                        padding: const EdgeInsets.only( top: 15, bottom: 5 ),
                        child: Row(
                          children: [

                            Expanded(
                              child: Text(
                                FlutterI18n.translate(context, "pages.dashboard.last_transactions"),
                                style: theme.textTheme.titleMedium?.apply(
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),

                            TextButton(
                              onPressed: () => Session.navigation.push(ReleasesPath().releases, object: _hideValues),
                              child: Text(
                                FlutterI18n.translate(context, "pages.dashboard.see_all"),
                              ),
                            ),

                          ],
                        ),
                      ),

                      LastReleasesWidget(
                        releaseMobx: _releaseMobx,
                        isHidden: _hideValues,
                      ),

                    ],
                  ),
                  ),
                ),
              );

            },
          ),
        ),
    );
  }
}
