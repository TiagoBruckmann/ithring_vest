import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Card of a section of the settings: icon, title and the tiles of the section.
class SettingsSectionWidget extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  const SettingsSectionWidget({ super.key, required this.title, required this.icon, required this.children });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final borderColor = AppSemanticColors.of(context).subtleBorder;

    // A Material (not a decorated box), so the tiles paint their ink splashes on the card.
    return Material(
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              spacing: 12,
              children: [

                CircleAvatar(
                  radius: 18,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    icon,
                    size: 20,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),

                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      FlutterI18n.translate(context, title),
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),

              ],
            ),
          ),

          for ( final ( index, child ) in children.indexed ) ...[

            if ( index > 0 )
              Divider(height: 1, color: borderColor),

            child,

          ],

          const SizedBox(height: 8),

        ],
      ),
    );
  }
}
