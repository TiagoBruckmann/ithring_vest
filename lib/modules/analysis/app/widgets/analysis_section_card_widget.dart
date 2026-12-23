import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Card of a section of the analysis: title, optional [trailing] action and content.
class AnalysisSectionCardWidget extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;
  const AnalysisSectionCardWidget({ super.key, required this.title, required this.child, this.trailing });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppSemanticColors.of(context).subtleBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            children: [

              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    FlutterI18n.translate(context, title),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),

              // Shares the row with the title, so a long action never squeezes it.
              if ( trailing case final action? )
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: action,
                  ),
                ),

            ],
          ),

          const SizedBox(height: 12),

          child,

        ],
      ),
    );
  }
}
