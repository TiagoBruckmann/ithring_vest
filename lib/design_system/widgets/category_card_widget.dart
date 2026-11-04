import 'package:flutter/material.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:ithring_vest/session.dart';

class CategoryCardWidget extends StatelessWidget {
  final CategoryEntity category;
  const CategoryCardWidget({ super.key, required this.category });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    final semanticColors = AppSemanticColors.of(context);
    Color color = semanticColors.nonEssentialExpense;
    if ( category.isRevenue ) {
      color = semanticColors.revenue;
    } else if ( category.isEssentialExpense ) {
      color = semanticColors.essentialExpense;
    }

    return Padding(
      padding: const EdgeInsets.only( bottom: 6 ),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: theme.colorScheme.tertiary.withValues(alpha: 0.3),
          ),
        ),
        child: ListTile(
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
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Text(
                FlutterI18n.translate(context, category.name),
                style: theme.textTheme.bodyLarge,
              ),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Text.rich(
                        TextSpan(
                          text: ( category.isRevenue )
                            ? FlutterI18n.translate(context, "pages.categories.revenue")
                            : ( category.isEssentialExpense )
                            ? FlutterI18n.translate(context, "pages.categories.essential_category")
                            : FlutterI18n.translate(context, "pages.categories.non_essential_category"),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: color,
                          ),
                          children: [

                            TextSpan(
                              text: " ${FlutterI18n.translate(context, "pages.categories.monthly")}",
                              style: theme.textTheme.bodyMedium,
                            ),

                          ],
                        ),
                      ),

                      Text(
                        "${Session.coinFormatter.intToCoin(category.valueLimit, leftSymbol: category.coinSymbol, thousandSeparator: category.thousandSeparator, decimalSeparator: category.decimalSeparator, decimalPlaces: category.decimalPlaces)} / ${Session.coinFormatter.intToCoin(category.valueSpent, leftSymbol: category.coinSymbol, thousandSeparator: category.thousandSeparator, decimalSeparator: category.decimalSeparator, decimalPlaces: category.decimalPlaces)}",
                        style: theme.textTheme.bodyMedium,
                      ),

                    ],
                  ),

                  Text(
                    Session.coinFormatter.intToPercentage(category.percentage),
                    style: theme.textTheme.titleLarge!.apply(
                      color: color,
                    ),
                  ),

                ],
              ),

            ],
          ),
          subtitle: LinearProgressIndicator(
            minHeight: 5,
            value: Session.coinFormatter.percentageToDouble(category.percentage),
            color: color,
          ),
        ),
      ),
    );
  }
}
