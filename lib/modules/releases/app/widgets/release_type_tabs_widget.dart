import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/design_system/style/release_type_style.dart';
import 'package:material_ui/material_ui.dart';

/// Tabs Expense / Revenue / Transfer / Investment, each with the color of its kind.
class ReleaseTypeTabsWidget extends StatelessWidget {
  final ReleaseTypeEnum selected;
  final ValueChanged<ReleaseTypeEnum> onSelected;
  const ReleaseTypeTabsWidget({ super.key, required this.selected, required this.onSelected });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Row(
      spacing: 8,
      children: [

        for ( final type in ReleaseTypeEnum.formTypes )
          Expanded(
            child: _TypeTab(
              type: type,
              isSelected: type == selected,
              color: ReleaseTypeStyle.colorOf(context, type),
              inactiveColor: theme.colorScheme.onSurface,
              onTap: () => onSelected(type),
            ),
          ),

      ],
    );
  }
}

class _TypeTab extends StatelessWidget {
  final ReleaseTypeEnum type;
  final bool isSelected;
  final Color color;
  final Color inactiveColor;
  final VoidCallback onTap;
  const _TypeTab({ required this.type, required this.isSelected, required this.color, required this.inactiveColor, required this.onTap });

  @override
  Widget build(BuildContext context) {

    final label = FlutterI18n.translate(context, "pages.releases.types.${type.name}");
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
          // Four tabs share a phone width: the icon goes above the label, and a long label
          // ("Transferência") is scaled down instead of cut (the semantics keep the full name).
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [

              Icon(
                ReleaseTypeStyle.iconOf(type),
                color: foreground,
                size: 18,
              ),

              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
