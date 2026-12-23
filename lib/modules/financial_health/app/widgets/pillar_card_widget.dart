import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/design_system/style/financial_health_style.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/// One pillar of the financial health: score, bar and a short message by range. A pending pillar
/// shows that its data is still missing.
class PillarCardWidget extends StatelessWidget {
  final PillarResultEntity pillar;
  final VoidCallback onTap;
  const PillarCardWidget({ super.key, required this.pillar, required this.onTap });

  /// Message range of the pillar: high (70+), medium (50–69), low or pending.
  String get _range {
    final points = pillar.points;
    if ( points == null ) {
      return "pending";
    }

    if ( points >= 70 ) {
      return "high";
    }

    return ( points >= 50 ) ? "medium" : "low";
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final color = FinancialHealthStyle.pillarColor(context, pillar.pillar);
    final points = pillar.points;
    final key = pillar.pillar.key;
    final title = FlutterI18n.translate(context, "pages.financial_health.pillar.$key.title");

    return Semantics(
      button: true,
      label: ( points == null )
        ? "$title, ${FlutterI18n.translate(context, "pages.financial_health.pending")}"
        : "$title, ${FlutterI18n.translate(context, "pages.financial_health.score_semantics", translationParams: { "score": "$points" })}",
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: HealthSectionCardWidget(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [

                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 22,
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(FinancialHealthStyle.pillarIcon(pillar.pillar), color: color),
                  ),
                ),

                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [

                        Row(
                          children: [

                            Expanded(
                              child: Text(
                                title,
                                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),

                            const Icon(Icons.chevron_right),

                          ],
                        ),

                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: ( points == null ) ? "—" : "$points",
                                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              TextSpan(
                                text: " / 100",
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),

                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ( points ?? 0 ) / 100,
                            minHeight: 6,
                            color: color,
                            backgroundColor: theme.colorScheme.surfaceContainerHighest,
                          ),
                        ),

                        Text(
                          FlutterI18n.translate(context, "pages.financial_health.pillar.$key.$_range"),
                          style: theme.textTheme.bodySmall,
                        ),

                        if ( pillar.isPartial && !pillar.isPending )
                          Text(
                            FlutterI18n.translate(context, "pages.financial_health.pillar_partial"),
                            style: theme.textTheme.labelSmall,
                          ),

                      ],
                    ),
                  ),
                ),

              ],
            ),
          ),
        ),
      ),
    );
  }
}
