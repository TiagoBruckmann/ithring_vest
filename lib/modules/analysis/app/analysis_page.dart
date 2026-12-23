import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';
import 'package:ithring_vest/core/routes/paths/analysis_path.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:ithring_vest/design_system/widgets/exit_app_dialog.dart';
import 'package:ithring_vest/design_system/widgets/financial_score_widget.dart';
import 'package:ithring_vest/design_system/widgets/store_result_listener.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/analysis/app/cubit/analysis_cubit.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/distribution_card_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/investments_missing_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/monthly_evolution_chart_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_card_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_status_banner_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Financial health analysis (tab "Análise" of the bottom bar): score, distribution of what was
/// released in a month, the user's strategy and the evolution of the last months.
class AnalysisPage extends StatefulWidget {
  const AnalysisPage({ super.key });

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {

  final _userMobx = getIt<UserMobx>();
  final _categoryMobx = getIt<CategoryMobx>();
  final _quoteMobx = getIt<QuoteMobx>();
  final _cubit = getIt<AnalysisCubit>();

  @override
  void initState() {
    super.initState();

    // Categories loaded before the month turned belong to the previous month: they are loaded again,
    // otherwise that month would be shown twice (as a past month and as the current one).
    final isPreviousMonth = _categoryMobx.isLoaded && _categoryMobx.loadedMonthKey != _cubit.currentMonthKey;
    _userMobx.loadUserData(forceRefresh: isPreviousMonth);
    _cubit.load(coinAcronym: _userMobx.user.coinAcronym);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _showComingSoon() => showInfo("shared.coming_soon");

  Future<void> _showInfo( BuildContext context ) async {
    await showDialog<void>(
      context: context,
      builder: ( dialogContext ) => AlertDialog(
        title: Text(
          FlutterI18n.translate(dialogContext, "pages.analysis.info.title"),
        ),
        content: Text(
          FlutterI18n.translate(dialogContext, "pages.analysis.info.body"),
        ),
        actions: [

          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              FlutterI18n.translate(dialogContext, "pages.analysis.info.close"),
            ),
          ),

        ],
      ),
    );
  }

  Future<void> _refresh( AnalysisCubit cubit ) async {
    await Future.wait([
      _userMobx.loadUserData(forceRefresh: true),
      cubit.load(coinAcronym: _userMobx.user.coinAcronym),
    ]);
  }

  @override
  Widget build(BuildContext context) {

    final cubit = _cubit;

    return BlocProvider.value(
      value: cubit,
      child: BlocListener<AnalysisCubit, AnalysisState>(
        listener: ( _, state ) {
          if ( state is AnalysisMessageState ) {
            showError(state.message);
          }
        },
        child: Builder(
        builder: (context) {

          return StoreResultListener(
            select: () => _categoryMobx.loadResult,
            child: VerifyConnectionWidget(
              popFunction: () => showExitAppDialog(context),
              canPop: false,
              keyAppBar: "pages.analysis.app_bar",
              actionWidgets: [

                IconButton(
                  tooltip: FlutterI18n.translate(context, "pages.analysis.info.tooltip"),
                  onPressed: () => _showInfo(context),
                  icon: const Icon(Icons.info_outline),
                ),

                IconButton(
                  tooltip: FlutterI18n.translate(context, "pages.analysis.notifications"),
                  onPressed: _showComingSoon,
                  icon: const Icon(Icons.notifications_none_rounded),
                ),

              ],
              bottomNavigationBar: const BottomNavigationBarWidget(
                selectedIndex: 1,
              ),
              child: RefreshIndicator(
                onRefresh: () => _refresh(cubit),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [

                      const FinancialScoreWidget(
                        showSeeDetailsBtn: true,
                      ),

                      BlocBuilder<AnalysisCubit, AnalysisState>(
                        buildWhen: ( previous, next ) => next is! AnalysisMessageState,
                        builder: ( context, state ) => Observer(
                          builder: (context) {

                            if ( state is AnalysisErrorState || ( !_categoryMobx.isLoaded && _categoryMobx.loadResult is StoreFailure ) ) {
                              return _AnalysisErrorWidget(
                                onRetry: () => _refresh(cubit),
                              );
                            }

                            if ( state is! AnalysisSuccessState || !_categoryMobx.isLoaded ) {
                              return const Padding(
                                padding: EdgeInsets.symmetric( vertical: 24 ),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            final user = _userMobx.user;
                            final current = cubit.currentMonth(_categoryMobx.totals, coinAcronym: user.coinAcronym, quotes: _quoteMobx.snapshot);
                            final months = <MonthlySummaryEntity>[...state.pastMonths, current];
                            final distributions = months.map((month) => SpendingDistribution(month, user.financialBalance)).toList();
                            final selected = distributions.lastWhere(
                              (month) => month.summary.monthKey == state.selectedMonthKey,
                              orElse: () => distributions.last,
                            );

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 12,
                              children: [

                                if ( state.currentInvestments == null )
                                  InvestmentsMissingWidget(
                                    onRetry: () => cubit.load(coinAcronym: user.coinAcronym),
                                  ),

                                DistributionCardWidget(
                                  distribution: selected,
                                  user: user,
                                  monthKeys: months.map((month) => month.monthKey).toList(),
                                  selectedMonthKey: selected.summary.monthKey,
                                  currentMonthKey: current.monthKey,
                                  onMonthSelected: cubit.selectMonth,
                                ),

                                StrategyStatusBannerWidget(
                                  status: selected.status,
                                ),

                                StrategyCardWidget(
                                  distribution: selected,
                                  user: user,
                                  onEdit: () => Session.navigation.push(AnalysisPath().financialStrategy),
                                ),

                                MonthlyEvolutionChartWidget(
                                  months: distributions,
                                ),

                              ],
                            );

                          },
                        ),
                      ),

                    ],
                  ),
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

class _AnalysisErrorWidget extends StatelessWidget {
  final VoidCallback onRetry;
  const _AnalysisErrorWidget({ required this.onRetry });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric( vertical: 24 ),
      child: Column(
        spacing: 8,
        children: [

          Text(
            FlutterI18n.translate(context, "pages.analysis.load_error"),
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),

          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(
              FlutterI18n.translate(context, "pages.analysis.retry"),
            ),
          ),

        ],
      ),
    );
  }
}
