import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_indicator_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/// "Destaques e pontos de atenção": indicators with a good result and the ones that can improve.
class HealthHighlightsWidget extends StatelessWidget {
  final List<FinancialHealthIndicatorEnum> strengths;
  final List<FinancialHealthIndicatorEnum> improvements;
  const HealthHighlightsWidget({ super.key, required this.strengths, required this.improvements });

  @override
  Widget build(BuildContext context) {

    final colors = AppSemanticColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [

        _HighlightCardWidget(
          title: "pages.financial_health.highlights.strengths",
          empty: "pages.financial_health.highlights.strengths_empty",
          prefix: "pages.financial_health.strength",
          indicators: strengths,
          color: colors.healthGood,
          icon: Icons.check_circle_outline_rounded,
        ),

        _HighlightCardWidget(
          title: "pages.financial_health.highlights.improvements",
          empty: "pages.financial_health.highlights.improvements_empty",
          prefix: "pages.financial_health.improvement",
          indicators: improvements,
          color: colors.healthAverage,
          icon: Icons.warning_amber_rounded,
        ),

      ],
    );
  }
}

class _HighlightCardWidget extends StatelessWidget {
  final String title, empty, prefix;
  final List<FinancialHealthIndicatorEnum> indicators;
  final Color color;
  final IconData icon;
  const _HighlightCardWidget({ required this.title, required this.empty, required this.prefix, required this.indicators, required this.color, required this.icon });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return HealthSectionCardWidget(
      title: title,
      borderColor: color,
      leading: Icon(icon, color: color),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [

          if ( indicators.isEmpty )
            Text(
              FlutterI18n.translate(context, empty),
              style: theme.textTheme.bodyMedium,
            ),

          for ( final indicator in indicators )
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [

                Padding(
                  padding: const EdgeInsets.only( top: 2 ),
                  child: Icon(icon, size: 18, color: color),
                ),

                Expanded(
                  child: Text(
                    FlutterI18n.translate(context, "$prefix.${indicator.key}"),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),

              ],
            ),

        ],
      ),
    );
  }
}
