import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// Tabs of the planning screen (Categories / Goals), in the style of the release type tabs.
class PlanningTabsWidget extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;
  const PlanningTabsWidget({ super.key, required this.selected, required this.onSelected });

  static const List<( String label, IconData icon )> tabs = [
    ( "pages.planning.tabs.categories", Icons.category_outlined ),
    ( "pages.planning.tabs.goals", Icons.flag_outlined ),
  ];

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Row(
      spacing: 8,
      children: [

        for ( int index = 0; index < tabs.length; index++ )
          Expanded(
            child: _PlanningTab(
              label: FlutterI18n.translate(context, tabs[index].$1),
              icon: tabs[index].$2,
              isSelected: index == selected,
              color: theme.colorScheme.primary,
              inactiveColor: theme.colorScheme.onSurface,
              onTap: () => onSelected(index),
            ),
          ),

      ],
    );
  }
}

class _PlanningTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color color;
  final Color inactiveColor;
  final VoidCallback onTap;
  const _PlanningTab({ required this.label, required this.icon, required this.isSelected, required this.color, required this.inactiveColor, required this.onTap });

  @override
  Widget build(BuildContext context) {

    final foreground = ( isSelected ) ? color : inactiveColor;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: ( isSelected ) ? color.withValues(alpha: 0.2) : null,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: ( isSelected ) ? color : inactiveColor.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [

              Icon(icon, color: foreground, size: 18),

              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: foreground,
                    fontWeight: ( isSelected ) ? FontWeight.w600 : null,
                  ),
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }
}
