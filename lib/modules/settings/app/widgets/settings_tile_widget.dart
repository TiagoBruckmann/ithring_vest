import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// Item of a settings section. Without [onTap] and with [isComingSoon] it shows the "coming soon"
/// badge; with [value] it shows the value (e.g. the version or the main currency).
class SettingsTileWidget extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final String? value;
  final bool isComingSoon;
  final VoidCallback? onTap;
  const SettingsTileWidget({ super.key, required this.title, required this.icon, this.subtitle, this.value, this.isComingSoon = false, this.onTap });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final value = this.value;
    final subtitle = this.subtitle;

    return ListTile(
      minTileHeight: 56,
      onTap: onTap,
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(
        FlutterI18n.translate(context, title),
        style: theme.textTheme.bodyLarge,
      ),
      subtitle: ( subtitle == null )
        ? null
        : Text(
          FlutterI18n.translate(context, subtitle),
          style: theme.textTheme.bodySmall,
        ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [

          if ( value != null )
            Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),

          if ( isComingSoon )
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                FlutterI18n.translate(context, "pages.settings.coming_soon"),
                style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),

          if ( onTap != null )
            ExcludeSemantics(
              child: Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
            ),

        ],
      ),
    );
  }
}
