import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/enums/category_type_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Kind of the category (revenue, essential or non essential). [onSelected] null disables the chips.
/// The chips not selected are faded, so the selected kind stands out.
class CategoryTypeChipsWidget extends StatelessWidget {
  final CategoryTypeEnum selected;
  final ValueChanged<CategoryTypeEnum>? onSelected;
  const CategoryTypeChipsWidget({ super.key, required this.selected, this.onSelected });

  static const double unselectedOpacity = 0.45;

  Color _colorOf( BuildContext context, CategoryTypeEnum type ) {
    final semanticColors = AppSemanticColors.of(context);
    return switch ( type ) {
      CategoryTypeEnum.revenue => semanticColors.revenue,
      CategoryTypeEnum.essential => semanticColors.essentialExpense,
      CategoryTypeEnum.nonEssential => semanticColors.nonEssentialExpense,
    };
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final onSelected = this.onSelected;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [

        for ( final type in CategoryTypeEnum.values )
          AnimatedOpacity(
            opacity: ( type == selected ) ? 1 : unselectedOpacity,
            duration: const Duration(milliseconds: 180),
            child: ChoiceChip(
              label: Text(
                FlutterI18n.translate(context, "pages.categories.form.types.${type.name}"),
              ),
              selected: type == selected,
              showCheckmark: false,
              onSelected: ( onSelected == null ) ? null : ( _ ) => onSelected(type),
              labelStyle: theme.textTheme.bodyMedium?.copyWith(
                color: _colorOf(context, type),
                fontWeight: ( type == selected ) ? FontWeight.w600 : null,
              ),
              selectedColor: _colorOf(context, type).withValues(alpha: 0.2),
              disabledColor: ( type == selected ) ? _colorOf(context, type).withValues(alpha: 0.2) : null,
              side: BorderSide(
                color: _colorOf(context, type).withValues(alpha: ( type == selected ) ? 1 : 0.4),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

      ],
    );
  }
}
