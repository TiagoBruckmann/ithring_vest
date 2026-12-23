import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Constructive tip about the share of the investments.
class StrategyTipWidget extends StatelessWidget {
  const StrategyTipWidget({ super.key });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final color = AppSemanticColors.of(context).revenue;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [

          ExcludeSemantics(
            child: Icon(Icons.lightbulb_outline_rounded, color: color),
          ),

          Expanded(
            child: Text(
              FlutterI18n.translate(context, "pages.financial_strategy.tip"),
              style: theme.textTheme.bodyMedium,
            ),
          ),

        ],
      ),
    );
  }
}
