import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_formatter.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/// "Evolução mensal": share of the revenue of each group in the last months (oldest first).
/// A month without revenue has no share, so it is a gap in the lines; so are the investments and the
/// leftover of a month whose investments could not be loaded.
class MonthlyEvolutionChartWidget extends StatelessWidget {
  final List<SpendingDistribution> months;
  const MonthlyEvolutionChartWidget({ super.key, required this.months });

  /// Y axis: at least 100%, growing in steps of 25% when a group goes above the revenue.
  double get _maxY {
    double max = 100;
    for ( final month in months ) {
      for ( final value in [month.essentialPercentage, month.nonEssentialPercentage, month.investmentsPercentage, month.leftoverPercentage] ) {
        final percentage = value / 100;
        if ( percentage > max ) {
          max = percentage;
        }
      }
    }

    return ( max / 25 ).ceil() * 25;
  }

  List<FlSpot> _spots( int Function( SpendingDistribution month ) percentage, { bool needsInvestments = false } ) {
    return [
      for ( int i = 0; i < months.length; i++ )
        ( months[i].hasRevenue && !( needsInvestments && months[i].summary.isInvestmentsMissing ) ) ? FlSpot(i.toDouble(), percentage(months[i]) / 100) : FlSpot.nullSpot,
    ];
  }

  LineChartBarData _line( List<FlSpot> spots, Color color ) {
    return LineChartBarData(
      spots: spots,
      color: color,
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final hasData = months.any((month) => month.hasRevenue);

    final groups = [
      ( "essential", colors.essentialExpense ),
      ( "non_essential", colors.nonEssentialExpense ),
      ( "investments", colors.investment ),
      ( "leftover", colors.revenue ),
    ];

    return AnalysisSectionCardWidget(
      title: "pages.analysis.evolution.title",
      trailing: Text(
        FlutterI18n.translate(context, "pages.analysis.evolution.period"),
        style: theme.textTheme.bodySmall,
      ),
      child: ( !hasData )
        ? Padding(
            padding: const EdgeInsets.symmetric( vertical: 24 ),
            child: Center(
              child: Text(
                FlutterI18n.translate(context, "pages.analysis.evolution.empty"),
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
          )
        : Column(
            children: [

              Semantics(
                label: FlutterI18n.translate(context, "pages.analysis.evolution.semantics"),
                excludeSemantics: true,
                child: SizedBox(
                  height: 180,
                  child: LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: ( months.length - 1 ).toDouble(),
                      minY: 0,
                      maxY: _maxY,
                      lineTouchData: const LineTouchData(enabled: false),
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: 25,
                        getDrawingHorizontalLine: ( _ ) => FlLine(
                          color: AppSemanticColors.of(context).subtleBorder,
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            interval: 25,
                            getTitlesWidget: ( value, meta ) => SideTitleWidget(
                              meta: meta,
                              child: Text("${value.toInt()}%", style: theme.textTheme.labelSmall),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            getTitlesWidget: ( value, meta ) => SideTitleWidget(
                              meta: meta,
                              child: Text(
                                AnalysisFormatter.shortMonthName(context, months[value.toInt()].summary.monthKey),
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                          ),
                        ),
                      ),
                      lineBarsData: [
                        _line(_spots((month) => month.essentialPercentage), colors.essentialExpense),
                        _line(_spots((month) => month.nonEssentialPercentage), colors.nonEssentialExpense),
                        _line(_spots((month) => month.investmentsPercentage, needsInvestments: true), colors.investment),
                        _line(_spots((month) => month.leftoverPercentage, needsInvestments: true), colors.revenue),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 4,
                children: [

                  for ( final ( key, color ) in groups )
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [

                        Icon(Icons.circle, size: 10, color: color),

                        Text(
                          FlutterI18n.translate(context, "pages.analysis.groups.$key"),
                          style: theme.textTheme.bodySmall,
                        ),

                      ],
                    ),

                ],
              ),

            ],
          ),
    );
  }
}
