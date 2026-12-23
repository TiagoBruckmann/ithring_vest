import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Row with the first categories of the release; "see all" opens every option in a bottom sheet.
class ReleaseCategoryPickerWidget extends StatelessWidget {
  final List<CategoryEntity> categories;
  final CategoryEntity? selected;
  final Color color;
  final ValueChanged<CategoryEntity> onSelected;

  /// ISO code shown on a category in another currency than the release (null: same currency).
  final String? Function( CategoryEntity category ) coinBadgeOf;
  const ReleaseCategoryPickerWidget({ super.key, required this.categories, required this.selected, required this.color, required this.onSelected, required this.coinBadgeOf });

  /// Categories shown in the row (the selected one is always visible).
  static const int visibleCount = 4;

  List<CategoryEntity> _visible() {
    final visible = categories.take(visibleCount).toList();
    final selected = this.selected;
    if ( selected != null && !visible.contains(selected) ) {
      visible[visible.length - 1] = selected;
    }

    return visible;
  }

  Future<void> _showAll( BuildContext context ) async {
    final category = await showModalBottomSheet<CategoryEntity>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: ( _ ) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [

              for ( final category in categories )
                _CategoryItem(
                  category: category,
                  isSelected: category == selected,
                  color: color,
                  coinBadge: coinBadgeOf(category),
                  onTap: () => Navigator.of(context).pop(category),
                ),

            ],
          ),
        ),
      ),
    );

    if ( category != null ) {
      onSelected(category);
    }
  }

  @override
  Widget build(BuildContext context) {

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [

        for ( final category in _visible() )
          _CategoryItem(
            category: category,
            isSelected: category == selected,
            color: color,
            coinBadge: coinBadgeOf(category),
            onTap: () => onSelected(category),
          ),

        if ( categories.length > visibleCount )
          Semantics(
            button: true,
            label: FlutterI18n.translate(context, "pages.releases.see_all"),
            excludeSemantics: true,
            child: InkWell(
              onTap: () => _showAll(context),
              borderRadius: BorderRadius.circular(12),
              child: const SizedBox(
                width: 64,
                height: 64,
                child: Icon(Icons.more_horiz),
              ),
            ),
          ),

      ],
    );
  }
}

class _CategoryItem extends StatelessWidget {
  final CategoryEntity category;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;
  final String? coinBadge;
  const _CategoryItem({ required this.category, required this.isSelected, required this.color, required this.onTap, this.coinBadge });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final name = FlutterI18n.translate(context, category.name);
    final coinBadge = this.coinBadge;

    return Semantics(
      button: true,
      selected: isSelected,
      label: ( coinBadge == null ) ? name : "$name ($coinBadge)",
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 72,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: ( isSelected ) ? color.withValues(alpha: 0.2) : null,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: ( isSelected ) ? color : theme.colorScheme.onSurface.withValues(alpha: 0.2),
              width: ( isSelected ) ? 2 : 1,
            ),
          ),
          child: Column(
            spacing: 4,
            children: [

              AppIconWidget(icon: category.icon, fallback: Icons.category_outlined),

              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall,
              ),

              if ( coinBadge != null )
                Text(
                  coinBadge,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),

            ],
          ),
        ),
      ),
    );
  }
}
