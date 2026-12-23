import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:material_ui/material_ui.dart';

/// Large money field of the release, with the color of its kind.
class ReleaseAmountFieldWidget extends StatelessWidget {
  final MoneyMaskedTextController controller;
  final Color color;
  final FormFieldValidator<String> validator;
  final String semanticsLabel;
  final ValueChanged<String>? onChanged;

  /// The amount of a purchase in a closed invoice cannot change.
  final bool isEnabled;
  const ReleaseAmountFieldWidget({ super.key, required this.controller, required this.color, required this.validator, required this.semanticsLabel, this.onChanged, this.isEnabled = true });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Semantics(
      textField: true,
      label: semanticsLabel,
      child: TextFormField(
        controller: controller,
        enabled: isEnabled,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        validator: validator,
        onChanged: onChanged,
        style: theme.textTheme.headlineMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
        ),
        decoration: InputDecoration(
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          suffixIcon: Icon(
            ( isEnabled ) ? Icons.edit_outlined : Icons.lock_outline,
            color: color,
          ),
        ),
      ),
    );
  }
}
