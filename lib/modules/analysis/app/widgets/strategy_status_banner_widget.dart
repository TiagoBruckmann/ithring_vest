import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/strategy_status.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_formatter.dart';
import 'package:material_ui/material_ui.dart';

/// Whether the released expenses of the month are within the user's strategy. The message is
/// always constructive (product rule of the financial health communication).
class StrategyStatusBannerWidget extends StatelessWidget {
  final StrategyStatus status;
  const StrategyStatusBannerWidget({ super.key, required this.status });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    final ( String key, int? value, IconData icon, Color color ) = switch ( status ) {
      StrategyNoRevenue() => ( "no_revenue", null, Icons.info_outline, theme.colorScheme.onSurface ),
      StrategyOverEssential(:final difference) => ( "over_essential", difference, Icons.warning_amber_rounded, theme.colorScheme.onTertiary ),
      StrategyOverNonEssential(:final difference) => ( "over_non_essential", difference, Icons.warning_amber_rounded, theme.colorScheme.onTertiary ),
      StrategyWithin(:final essentialMargin) => ( "within", essentialMargin, Icons.track_changes, theme.primaryColor ),
    };

    final params = {
      if ( value != null ) "value": AnalysisFormatter.percentage(value),
    };

    return Semantics(
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color, size: 20),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text(
                    FlutterI18n.translate(context, "pages.analysis.status.$key.title"),
                    style: theme.textTheme.titleSmall?.copyWith(color: color, fontWeight: FontWeight.w600),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    FlutterI18n.translate(context, "pages.analysis.status.$key.subtitle", translationParams: params),
                    style: theme.textTheme.bodySmall,
                  ),

                ],
              ),
            ),

          ],
        ),
      ),
    );
  }
}
