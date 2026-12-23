import 'package:material_ui/material_ui.dart';

/// A label on the left and an amount on the right that never overflow: the label is ellipsized
/// and a long amount (up to 999.999.999.999,99) is scaled down instead of being cut.
class LabelAmountRowWidget extends StatelessWidget {
  const LabelAmountRowWidget({
    super.key,
    required this.label,
    required this.amount,
    this.labelStyle,
    this.amountStyle,
  });

  final String label;
  final String amount;
  final TextStyle? labelStyle;
  final TextStyle? amountStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 8,
      children: [

        Flexible(
          child: Text(
            label,
            style: labelStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),

        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              amount,
              style: amountStyle,
              maxLines: 1,
            ),
          ),
        ),

      ],
    );
  }
}
