import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// Applies the recommended model (50/30/20). The star is filled while the strategy is that model.
class StrategyRecommendedWidget extends StatelessWidget {
  final bool isRecommended;
  final VoidCallback? onTap;
  const StrategyRecommendedWidget({ super.key, required this.isRecommended, this.onTap });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;

    return Semantics(
      button: true,
      selected: isRecommended,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints( minHeight: 48 ),
            padding: const EdgeInsets.symmetric( horizontal: 16, vertical: 12 ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color),
            ),
            child: Row(
              spacing: 8,
              children: [

                Expanded(
                  child: Text(
                    FlutterI18n.translate(context, "pages.financial_strategy.recommended"),
                    style: theme.textTheme.titleSmall?.copyWith(color: color),
                  ),
                ),

                Icon(
                  ( isRecommended ) ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: color,
                ),

              ],
            ),
          ),
        ),
      ),
    );
  }
}
