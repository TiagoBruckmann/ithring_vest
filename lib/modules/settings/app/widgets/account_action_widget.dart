import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Card of an action on the account (delete it, sign out), in the error color.
class AccountActionWidget extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  const AccountActionWidget({ super.key, required this.title, required this.subtitle, required this.icon, required this.onTap });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final color = theme.colorScheme.error;

    return Material(
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppSemanticColors.of(context).subtleBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 64,
        onTap: onTap,
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(
          FlutterI18n.translate(context, title),
          style: theme.textTheme.bodyLarge?.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          FlutterI18n.translate(context, subtitle),
          style: theme.textTheme.bodySmall,
        ),
      ),
    );
  }
}
