import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/design_system/style/financial_health_style.dart';
import 'package:ithring_vest/design_system/widgets/circular_progress_painter_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Overall score with the level and its message. An incomplete evaluation is flagged as partial,
/// with the share of the data that could be evaluated.
class HealthScoreHeaderWidget extends StatelessWidget {
  final FinancialHealthEvaluationEntity evaluation;
  const HealthScoreHeaderWidget({ super.key, required this.evaluation });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final score = evaluation.score;
    final level = evaluation.level;
    final color = FinancialHealthStyle.levelColor(context, level, fallback: theme.colorScheme.onSurfaceVariant);
    final levelKey = level?.key ?? "pending";

    final ring = Semantics(
      label: ( score == null )
        ? FlutterI18n.translate(context, "pages.financial_health.no_score")
        : FlutterI18n.translate(context, "pages.financial_health.score_semantics", translationParams: { "score": "$score" }),
      child: ExcludeSemantics(
        child: SizedBox(
          width: 120,
          height: 120,
          child: CustomPaint(
            painter: CircularProgressPainterWidget(
              progress: ( score ?? 0 ) / 100,
              primaryColor: color,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  Text(
                    ( score == null ) ? "—" : "$score",
                    style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),

                  Text(
                    "/100",
                    style: theme.textTheme.bodyMedium,
                  ),

                ],
              ),
            ),
          ),
        ),
      ),
    );

    final levelChip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        FlutterI18n.translate(context, "pages.financial_health.level.$levelKey.label"),
        style: theme.textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );

    final message = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [

        Semantics(
          header: true,
          child: Text(
            FlutterI18n.translate(context, "pages.financial_health.level.$levelKey.title"),
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),

        Text(
          FlutterI18n.translate(context, "pages.financial_health.level.$levelKey.message"),
          style: theme.textTheme.bodyMedium,
        ),

        if ( !evaluation.isComplete )
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [

              Icon(Icons.info_outline, size: 18, color: theme.colorScheme.onSurfaceVariant),

              Expanded(
                child: Text(
                  FlutterI18n.translate(
                    context,
                    "pages.financial_health.partial",
                    translationParams: { "confidence": "${evaluation.dataConfidence}" },
                  ),
                  style: theme.textTheme.bodySmall,
                ),
              ),

            ],
          ),

      ],
    );

    return HealthSectionCardWidget(
      borderColor: color,
      child: LayoutBuilder(
        builder: ( context, constraints ) {

          final scoreColumn = Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [ring, levelChip],
          );

          // Side by side on wide screens; stacked on narrow ones or with a large font.
          if ( constraints.maxWidth < 360 || MediaQuery.textScalerOf(context).scale(1) > 1.3 ) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [Center(child: scoreColumn), message],
            );
          }

          return Row(
            spacing: 20,
            children: [
              scoreColumn,
              Expanded(child: message),
            ],
          );

        },
      ),
    );
  }
}
