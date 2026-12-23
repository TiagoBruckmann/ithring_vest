import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_formatter.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_section_card_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/exchange_rate_note_widget.dart';
import 'package:material_ui/material_ui.dart';

/// "Distribuição atual": what was released in the selected month (essential, non-essential and
/// the leftover of the revenue), as shares of the revenue. Without the investments of the month
/// (not loaded), they are shown together with the leftover, which still includes them.
class DistributionCardWidget extends StatelessWidget {
  final SpendingDistribution distribution;
  final UserEntity user;

  /// Months that can be selected (oldest first) and the one shown.
  final List<String> monthKeys;
  final String selectedMonthKey;
  final String currentMonthKey;
  final ValueChanged<String> onMonthSelected;
  const DistributionCardWidget({
    super.key,
    required this.distribution,
    required this.user,
    required this.monthKeys,
    required this.selectedMonthKey,
    required this.currentMonthKey,
    required this.onMonthSelected,
  });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final summary = distribution.summary;

    final groups = [
      _DistributionGroup("essential", summary.essentialSpent, distribution.essentialPercentage, colors.essentialExpense),
      _DistributionGroup("non_essential", summary.nonEssentialSpent, distribution.nonEssentialPercentage, colors.nonEssentialExpense),
      if ( !summary.isInvestmentsMissing )
        _DistributionGroup("investments", summary.investments, distribution.investmentsPercentage, colors.investment),
      _DistributionGroup(summary.isInvestmentsMissing ? "leftover_and_investments" : "leftover", summary.leftover, distribution.leftoverPercentage, colors.revenue),
    ];

    return AnalysisSectionCardWidget(
      title: "pages.analysis.distribution.title",
      trailing: DropdownButton<String>(
        value: selectedMonthKey,
        underline: const SizedBox.shrink(),
        borderRadius: BorderRadius.circular(12),
        style: theme.textTheme.titleSmall,
        onChanged: ( monthKey ) {
          if ( monthKey != null ) {
            onMonthSelected(monthKey);
          }
        },
        items: [

          for ( final monthKey in monthKeys.reversed )
            DropdownMenuItem(
              value: monthKey,
              child: Text(AnalysisFormatter.monthName(context, monthKey, currentMonthKey: currentMonthKey)),
            ),

        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [

          _DistributionContentWidget(distribution: distribution, user: user, groups: groups),

          ExchangeRateNoteWidget(
            summary: summary,
            user: user,
            isCurrentMonth: summary.monthKey == currentMonthKey,
          ),

        ],
      ),
    );
  }
}

/// The chart and its legend, or the empty state.
class _DistributionContentWidget extends StatelessWidget {
  final SpendingDistribution distribution;
  final UserEntity user;
  final List<_DistributionGroup> groups;
  const _DistributionContentWidget({ required this.distribution, required this.user, required this.groups });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final summary = distribution.summary;

    return ( summary.total <= 0 )
        ? Padding(
            padding: const EdgeInsets.symmetric( vertical: 24 ),
            child: Center(
              child: Text(
                FlutterI18n.translate(context, "pages.analysis.distribution.empty"),
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
          )
        : Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 16,
            children: [

              Semantics(
                label: FlutterI18n.translate(context, "pages.analysis.distribution.semantics", translationParams: {
                  "total": AnalysisFormatter.money(summary.total, user),
                }),
                excludeSemantics: true,
                child: SizedBox(
                  width: 150,
                  height: 150,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [

                      PieChart(
                        PieChartData(
                          startDegreeOffset: -90,
                          sectionsSpace: 2,
                          centerSpaceRadius: 50,
                          sections: [

                            for ( final group in groups )
                              if ( group.amount > 0 )
                                PieChartSectionData(
                                  value: group.amount.toDouble(),
                                  color: group.color,
                                  radius: 22,
                                  showTitle: false,
                                ),

                          ],
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric( horizontal: 28 ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [

                            FittedBox(
                              child: Text(
                                FlutterI18n.translate(context, "pages.analysis.distribution.total"),
                                style: theme.textTheme.labelMedium,
                                maxLines: 1,
                              ),
                            ),

                            FittedBox(
                              child: Text(
                                AnalysisFormatter.money(summary.total, user),
                                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),

                          ],
                        ),
                      ),

                    ],
                  ),
                ),
              ),

              ConstrainedBox(
                constraints: const BoxConstraints( maxWidth: 220 ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [

                    for ( final group in groups )
                      _DistributionLegendWidget(
                        group: group,
                        showPercentage: distribution.hasRevenue,
                        amount: AnalysisFormatter.money(group.amount, user),
                      ),

                  ],
                ),
              ),

            ],
          );
  }
}

class _DistributionGroup {
  final String key;
  final int amount, percentage;
  final Color color;
  const _DistributionGroup( this.key, this.amount, this.percentage, this.color );
}

class _DistributionLegendWidget extends StatelessWidget {
  final _DistributionGroup group;
  final bool showPercentage;
  final String amount;
  const _DistributionLegendWidget({ required this.group, required this.showPercentage, required this.amount });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final name = FlutterI18n.translate(context, "pages.analysis.groups.${group.key}");
    final title = ( showPercentage ) ? "${AnalysisFormatter.percentage(group.percentage)} $name" : name;

    return Semantics(
      label: "$title, $amount",
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Padding(
            padding: const EdgeInsets.only( top: 4, right: 8 ),
            child: Icon(Icons.circle, size: 10, color: group.color),
          ),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),

                Text(
                  amount,
                  style: theme.textTheme.bodySmall,
                ),

              ],
            ),
          ),

        ],
      ),
    );
  }
}
