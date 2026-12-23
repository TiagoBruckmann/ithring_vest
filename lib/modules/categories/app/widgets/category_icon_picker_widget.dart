import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Grid with the icons of the default categories; the selected one is highlighted.
class CategoryIconPickerWidget extends StatelessWidget {
  final List<IconEntity> icons;
  final IconEntity? selected;
  final ValueChanged<IconEntity> onSelected;
  const CategoryIconPickerWidget({ super.key, required this.icons, required this.selected, required this.onSelected });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [

        for ( int index = 0; index < icons.length; index++ )
          Semantics(
            button: true,
            selected: icons[index] == selected,
            label: FlutterI18n.translate(context, "pages.categories.form.icon_semantics", translationParams: {
              "index": "${index + 1}",
            }),
            excludeSemantics: true,
            child: InkWell(
              onTap: () => onSelected(icons[index]),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppIconWidget.colorOf(icons[index])?.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: ( icons[index] == selected ) ? theme.primaryColor : theme.colorScheme.tertiary.withValues(alpha: 0.3),
                    width: ( icons[index] == selected ) ? 2 : 1,
                  ),
                ),
                child: AppIconWidget(icon: icons[index], fallback: Icons.category_outlined),
              ),
            ),
          ),

      ],
    );
  }
}
