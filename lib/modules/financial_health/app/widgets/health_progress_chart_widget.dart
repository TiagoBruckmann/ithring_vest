import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_formatter.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/// "Seu progresso": overall score of the last months (oldest first). A month without score is a
/// gap in the line; with fewer than two months the chart explains that the history is starting.
class HealthProgressChartWidget extends StatelessWidget {
  final List<FinancialHealthRecordEntity> records;
  const HealthProgressChartWidget({ super.key, required this.records });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final scored = records.where((record) => record.evaluation.score != null).toList();

    return HealthSectionCardWidget(
      title: "pages.financial_health.progress.title",
      subtitle: "pages.financial_health.progress.subtitle",
      leading: Icon(Icons.bar_chart_rounded, color: theme.primaryColor),
      trailing: Text(
        FlutterI18n.translate(context, "pages.financial_health.progress.period"),
        style: theme.textTheme.bodySmall,
      ),
      child: ( scored.length < 2 )
        ? Padding(
            padding: const EdgeInsets.symmetric( vertical: 16 ),
            child: Center(
              child: Text(
                FlutterI18n.translate(context, "pages.financial_health.progress.empty"),
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
          )
        : Semantics(
            label: FlutterI18n.translate(
              context,
              "pages.financial_health.progress.semantics",
              translationParams: {
                "first": "${scored.first.evaluation.score}",
                "last": "${scored.last.evaluation.score}",
              },
            ),
            excludeSemantics: true,
            child: RepaintBoundary(
              child: SizedBox(
                height: 160,
                child: LineChart(
                  LineChartData(
                    minX: 0,
                    maxX: ( records.length - 1 ).toDouble(),
                    minY: 0,
                    maxY: 100,
                    lineTouchData: const LineTouchData(enabled: false),
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(
                      drawVerticalLine: false,
                      horizontalInterval: 50,
                      getDrawingHorizontalLine: ( _ ) => FlLine(color: colors.subtleBorder, strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          interval: 50,
                          getTitlesWidget: ( value, meta ) => SideTitleWidget(
                            meta: meta,
                            child: Text("${value.toInt()}", style: theme.textTheme.labelSmall),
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
                              HealthFormatter.shortMonthName(context, records[value.toInt()].monthKey),
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        color: colors.healthGood,
                        barWidth: 3,
                        spots: [
                          for ( int i = 0; i < records.length; i++ )
                            switch ( records[i].evaluation.score ) {
                              final int score => FlSpot(i.toDouble(), score.toDouble()),
                              null => FlSpot.nullSpot,
                            },
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
    );
  }
}
