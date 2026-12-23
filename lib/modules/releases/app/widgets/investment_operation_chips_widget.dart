import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:material_ui/material_ui.dart';

/// Operation of an investment: purchase or sale.
class InvestmentOperationChipsWidget extends StatelessWidget {
  final InvestmentOperationEnum selected;
  final Color color;
  final ValueChanged<InvestmentOperationEnum> onSelected;
  const InvestmentOperationChipsWidget({ super.key, required this.selected, required this.color, required this.onSelected });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Wrap(
      spacing: 8,
      children: [

        for ( final operation in InvestmentOperationEnum.values )
          ChoiceChip(
            avatar: Icon(
              operation.isBuy ? Icons.add_shopping_cart_rounded : Icons.sell_outlined,
              size: 18,
              color: ( operation == selected ) ? color : null,
            ),
            label: Text(FlutterI18n.translate(context, "pages.releases.operations.${operation.name}")),
            selected: operation == selected,
            showCheckmark: false,
            onSelected: ( _ ) => onSelected(operation),
            labelStyle: theme.textTheme.bodyMedium?.copyWith(
              color: ( operation == selected ) ? color : null,
              fontWeight: ( operation == selected ) ? FontWeight.w600 : null,
            ),
            selectedColor: color.withValues(alpha: 0.2),
            side: BorderSide(
              color: ( operation == selected ) ? color : theme.colorScheme.onSurface.withValues(alpha: 0.2),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),

      ],
    );
  }
}
