import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Card of a section of the financial health screen: optional title and trailing, and content.
class HealthSectionCardWidget extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final Color? borderColor;
  final Color? backgroundColor;
  final Widget child;
  const HealthSectionCardWidget({ super.key, required this.child, this.title, this.subtitle, this.leading, this.trailing, this.borderColor, this.backgroundColor });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final heading = title;
    final description = subtitle;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor ?? AppSemanticColors.of(context).subtleBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          if ( heading != null ) ...[

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [

                if ( leading case final icon? ) icon,

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [

                      Semantics(
                        header: true,
                        child: Text(
                          FlutterI18n.translate(context, heading),
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),

                      if ( description != null )
                        Text(
                          FlutterI18n.translate(context, description),
                          style: theme.textTheme.bodySmall,
                        ),

                    ],
                  ),
                ),

                if ( trailing case final action? ) action,

              ],
            ),

            const SizedBox(height: 12),

          ],

          child,

        ],
      ),
    );
  }
}
