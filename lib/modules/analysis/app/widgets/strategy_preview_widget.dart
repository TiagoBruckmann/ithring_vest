import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_formatter.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/// "Prévia da sua estratégia": the share of each group and, when the month has revenue, the value
/// it gives (revenue of the current month x share, in the user's currency).
class StrategyPreviewWidget extends StatelessWidget {
  final UserFinancialBalanceEntity balance;

  /// Revenue of the current month in minor units, in the user's currency.
  final int revenue;
  final UserEntity user;
  const StrategyPreviewWidget({ super.key, required this.balance, required this.revenue, required this.user });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final distribution = SpendingDistribution(
      MonthlySummaryEntity(
        monthKey: "",
        revenue: revenue,
        essentialSpent: 0,
        nonEssentialSpent: 0,
        coinAcronym: user.coinAcronym,
      ),
      balance,
    );

    final groups = [
      _PreviewGroup("essential", distribution.plannedEssential, distribution.essentialLimit, colors.essentialExpense),
      _PreviewGroup("non_essential", distribution.plannedNonEssential, distribution.nonEssentialLimit, colors.nonEssentialExpense),
      _PreviewGroup("investments", distribution.plannedInvestments, distribution.investmentsLimit, colors.investment),
    ];

    final total = AnalysisFormatter.percentage(( balance.sum * 100 ).round());

    return AnalysisSectionCardWidget(
      title: "pages.financial_strategy.preview",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [

          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 16,
            children: [

              Semantics(
                label: FlutterI18n.translate(context, "pages.financial_strategy.preview_semantics", translationParams: {
                  for ( final group in groups )
                    group.name: AnalysisFormatter.percentage(group.percentage),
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
                              if ( group.percentage > 0 )
                                PieChartSectionData(
                                  value: group.percentage.toDouble(),
                                  color: group.color,
                                  radius: 22,
                                  showTitle: false,
                                ),

                          ],
                        ),
                      ),

                      FittedBox(
                        child: Text(
                          total,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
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
                      _PreviewLegendWidget(
                        group: group,
                        amount: ( revenue > 0 ) ? AnalysisFormatter.money(group.amount, user) : null,
                      ),

                  ],
                ),
              ),

            ],
          ),

          if ( revenue <= 0 )
            Text(
              FlutterI18n.translate(context, "pages.financial_strategy.preview_no_revenue"),
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),

        ],
      ),
    );
  }
}

class _PreviewGroup {
  final String name;

  /// Share in the x100 scale (5000 = 50%) and the value it gives in minor units.
  final int percentage, amount;
  final Color color;
  const _PreviewGroup( this.name, this.percentage, this.amount, this.color );
}

class _PreviewLegendWidget extends StatelessWidget {
  final _PreviewGroup group;
  final String? amount;
  const _PreviewLegendWidget({ required this.group, this.amount });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final name = FlutterI18n.translate(context, "pages.analysis.groups.${group.name}");
    final percentage = AnalysisFormatter.percentage(group.percentage);
    final value = amount;

    return Semantics(
      label: [name, percentage, if ( value != null ) value].join(", "),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [

          Padding(
            padding: const EdgeInsets.only( top: 4 ),
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: group.color,
                shape: BoxShape.circle,
              ),
            ),
          ),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Text(
                  name,
                  style: theme.textTheme.titleSmall,
                ),

                if ( value != null )
                  Text(
                    value,
                    style: theme.textTheme.bodySmall,
                  ),

              ],
            ),
          ),

          Text(
            percentage,
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),

        ],
      ),
    );
  }
}
