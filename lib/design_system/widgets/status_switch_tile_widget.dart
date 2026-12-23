import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// Active/inactive switch used by the card and account forms.
class StatusSwitchTileWidget extends StatelessWidget {
  final bool isActive;
  final String activeTitle, activeSubtitle, inactiveTitle, inactiveSubtitle;
  final ValueChanged<bool> onChanged;

  const StatusSwitchTileWidget({
    super.key,
    required this.isActive,
    required this.activeTitle,
    required this.activeSubtitle,
    required this.inactiveTitle,
    required this.inactiveSubtitle,
    required this.onChanged,
  });

  @override
  Widget build( BuildContext context ) {

    final theme = Theme.of(context);
    final color = ( isActive ) ? theme.primaryColor : theme.colorScheme.error;

    return Container(
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color,
        ),
      ),
      child: ListTile(
        titleAlignment: ListTileTitleAlignment.top,
        leading: Padding(
          padding: const EdgeInsets.only( top: 5 ),
          child: Icon(
            ( isActive )
            ? Icons.check_circle
            : Icons.lock_open_outlined,
            color: color,
          ),
        ),
        title: Text(
          FlutterI18n.translate(context, ( isActive ) ? activeTitle : inactiveTitle),
          style: theme.textTheme.titleMedium?.copyWith(
            color: ( isActive )
              ? theme.colorScheme.onPrimary
              : theme.colorScheme.error,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          FlutterI18n.translate(context, ( isActive ) ? activeSubtitle : inactiveSubtitle),
          style: theme.textTheme.bodyMedium,
        ),
        trailing: Switch(
          value: isActive,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
