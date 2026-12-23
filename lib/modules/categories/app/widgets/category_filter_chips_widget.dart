import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/enums/category_filter_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

class CategoryFilterChipsWidget extends StatelessWidget {
  final CategoryFilterEnum selected;
  final ValueChanged<CategoryFilterEnum> onSelected;
  const CategoryFilterChipsWidget({ super.key, required this.selected, required this.onSelected });

  Color _colorOf( BuildContext context, CategoryFilterEnum filter ) {
    final semanticColors = AppSemanticColors.of(context);
    return switch ( filter ) {
      CategoryFilterEnum.all => Theme.of(context).colorScheme.onSurface,
      CategoryFilterEnum.essential => semanticColors.essentialExpense,
      CategoryFilterEnum.nonEssential => semanticColors.nonEssentialExpense,
      CategoryFilterEnum.revenue => semanticColors.revenue,
    };
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [

          for ( final filter in CategoryFilterEnum.values )
            ChoiceChip(
              label: Text(
                FlutterI18n.translate(context, "pages.categories.filters.${filter.name}"),
              ),
              selected: filter == selected,
              showCheckmark: false,
              onSelected: ( _ ) => onSelected(filter),
              labelStyle: theme.textTheme.bodyMedium?.copyWith(
                color: _colorOf(context, filter),
                fontWeight: ( filter == selected ) ? FontWeight.w600 : null,
              ),
              selectedColor: _colorOf(context, filter).withValues(alpha: 0.2),
              side: BorderSide(
                color: _colorOf(context, filter).withValues(alpha: ( filter == selected ) ? 1 : 0.4),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),

        ],
      ),
    );
  }
}
