import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/indicator_result_entity.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/design_system/style/financial_health_style.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_formatter.dart';
import 'package:material_ui/material_ui.dart';

/// Indicators of a pillar: score (or status), measured value and what each one evaluates.
/// The planning pillar offers the goals management.
class PillarDetailSheet extends StatelessWidget {
  final PillarResultEntity pillar;
  final VoidCallback onManageGoals;
  const PillarDetailSheet({ super.key, required this.pillar, required this.onManageGoals });

  static Future<void> show( BuildContext context, { required PillarResultEntity pillar, required VoidCallback onManageGoals }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: ( _ ) => PillarDetailSheet(pillar: pillar, onManageGoals: onManageGoals),
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final key = pillar.pillar.key;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [

            Semantics(
              header: true,
              child: Text(
                FlutterI18n.translate(context, "pages.financial_health.pillar.$key.title"),
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 4),

            Text(
              FlutterI18n.translate(
                context,
                "pages.financial_health.detail.weight",
                translationParams: { "weight": "${pillar.weight}" },
              ),
              style: theme.textTheme.bodySmall,
            ),

            const SizedBox(height: 16),

            for ( final indicator in pillar.indicators )
              _IndicatorTileWidget(indicator: indicator, color: FinancialHealthStyle.pillarColor(context, pillar.pillar)),

            if ( pillar.pillar == FinancialHealthPillarEnum.planning )
              Padding(
                padding: const EdgeInsets.only( top: 8 ),
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onManageGoals();
                  },
                  style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                  icon: const Icon(Icons.flag_outlined),
                  label: Text(FlutterI18n.translate(context, "pages.financial_health.detail.manage_goals")),
                ),
              ),

          ],
        ),
      ),
    );
  }
}

class _IndicatorTileWidget extends StatelessWidget {
  final IndicatorResultEntity indicator;
  final Color color;
  const _IndicatorTileWidget({ required this.indicator, required this.color });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final key = indicator.indicator.key;
    final score = indicator.score;
    final value = HealthFormatter.indicatorValue(context, indicator);
    final status = ( score == null )
      ? FlutterI18n.translate(context, "pages.financial_health.status.${indicator.status.key}")
      : "${HealthFormatter.points(score)} / 100";

    return Padding(
      padding: const EdgeInsets.only( bottom: 16 ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [

          Row(
            spacing: 8,
            children: [

              Expanded(
                child: Text(
                  FlutterI18n.translate(context, "pages.financial_health.indicator.$key.title"),
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),

              Text(
                status,
                style: theme.textTheme.titleSmall?.copyWith(color: ( score == null ) ? theme.colorScheme.onSurfaceVariant : color),
              ),

            ],
          ),

          if ( score != null )
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: score / 10000,
                minHeight: 4,
                color: color,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),

          if ( value != null )
            Text(
              FlutterI18n.translate(context, "pages.financial_health.detail.value", translationParams: { "value": value }),
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),

          Text(
            FlutterI18n.translate(context, "pages.financial_health.indicator.$key.description"),
            style: theme.textTheme.bodySmall,
          ),

          if ( indicator.isPartial )
            Text(
              FlutterI18n.translate(context, "pages.financial_health.detail.partial_currency"),
              style: theme.textTheme.labelSmall,
            ),

        ],
      ),
    );
  }
}
