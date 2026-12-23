import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// Notice that the investments of the current month could not be loaded, with the action to try
/// again. The rest of the analysis is still shown.
class InvestmentsMissingWidget extends StatelessWidget {
  final VoidCallback onRetry;
  const InvestmentsMissingWidget({ super.key, required this.onRetry });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurface;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [

              ExcludeSemantics(
                child: Icon(Icons.info_outline, color: color),
              ),

              Expanded(
                child: Text(
                  FlutterI18n.translate(context, "pages.analysis.investments_missing"),
                  style: theme.textTheme.bodyMedium,
                ),
              ),

            ],
          ),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(
                FlutterI18n.translate(context, "pages.analysis.retry"),
              ),
            ),
          ),

        ],
      ),
    );
  }
}
