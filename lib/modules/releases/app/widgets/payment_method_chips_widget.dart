import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:material_ui/material_ui.dart';

/// Payment methods of an expense (PIX, credit, debit...).
class PaymentMethodChipsWidget extends StatelessWidget {
  final List<PaymentMethodEntity> paymentMethods;
  final PaymentMethodEntity? selected;
  final Color color;
  final ValueChanged<PaymentMethodEntity> onSelected;
  const PaymentMethodChipsWidget({ super.key, required this.paymentMethods, required this.selected, required this.color, required this.onSelected });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [

          for ( final method in paymentMethods )
            ChoiceChip(
              label: Text(FlutterI18n.translate(context, method.name)),
              selected: method == selected,
              showCheckmark: false,
              onSelected: ( _ ) => onSelected(method),
              labelStyle: theme.textTheme.bodyMedium?.copyWith(
                color: ( method == selected ) ? color : null,
                fontWeight: ( method == selected ) ? FontWeight.w600 : null,
              ),
              selectedColor: color.withValues(alpha: 0.2),
              side: BorderSide(
                color: ( method == selected ) ? color : theme.colorScheme.onSurface.withValues(alpha: 0.2),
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
