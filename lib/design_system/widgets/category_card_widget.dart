import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class CategoryCardWidget extends StatelessWidget {
  final CategoryEntity category;

  /// Opens the category (e.g. its edition); null keeps the card read-only.
  final VoidCallback? onTap;
  const CategoryCardWidget({ super.key, required this.category, this.onTap });

  String _formatAmount( int value ) {
    return Session.coinFormatter.intToCoin(
      value,
      leftSymbol: category.coinSymbol,
      thousandSeparator: category.thousandSeparator,
      decimalSeparator: category.decimalSeparator,
      decimalPlaces: category.decimalPlaces,
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    final semanticColors = AppSemanticColors.of(context);
    Color color = semanticColors.nonEssentialExpense;
    String kind = "pages.categories.non_essential_category";
    if ( category.isRevenue ) {
      color = semanticColors.revenue;
      kind = "pages.categories.revenue";
    } else if ( category.isEssentialExpense ) {
      color = semanticColors.essentialExpense;
      kind = "pages.categories.essential_category";
    }

    final name = FlutterI18n.translate(context, category.name);
    final spent = _formatAmount(category.valueSpent);
    final limit = _formatAmount(category.valueLimit);
    final percentage = Session.coinFormatter.intToPercentage(category.usedPercentage, precision: 0);

    return Padding(
      padding: const EdgeInsets.only( bottom: 6 ),
      child: Semantics(
        container: true,
        excludeSemantics: true,
        button: onTap != null,
        onTap: onTap,
        label: FlutterI18n.translate(
          context,
          "pages.categories.semantics",
          translationParams: {
            "name": name,
            "kind": FlutterI18n.translate(context, kind),
            "spent": spent,
            "limit": limit,
            "percentage": percentage,
          },
        ),
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: theme.colorScheme.tertiary.withValues(alpha: 0.3),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            onTap: onTap,
            leading: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              color: AppIconWidget.colorOf(category.icon)?.withValues(alpha: 0.3),
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                child: AppIconWidget(icon: category.icon, fallback: Icons.category_outlined),
              ),
            ),
            title: Row(
              spacing: 8,
              children: [

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Text(
                        name,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      Text.rich(
                        TextSpan(
                          text: FlutterI18n.translate(context, kind),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: color,
                          ),
                          children: [

                            TextSpan(
                              text: " • ${FlutterI18n.translate(context, "pages.categories.monthly")}",
                              style: theme.textTheme.bodyMedium,
                            ),

                          ],
                        ),
                      ),

                      Text(
                        "$spent / $limit",
                        style: theme.textTheme.bodyMedium,
                      ),

                    ],
                  ),
                ),

                Text(
                  percentage,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: color,
                  ),
                ),

              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only( top: 6 ),
              child: LinearProgressIndicator(
                minHeight: 5,
                borderRadius: BorderRadius.circular(4),
                value: Session.coinFormatter.percentageToDouble(category.usedPercentage).clamp(0, 1).toDouble(),
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
