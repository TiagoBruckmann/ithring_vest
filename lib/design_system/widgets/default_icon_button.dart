import 'package:flutter/material.dart';
import 'package:flutter_i18n/flutter_i18n.dart';

class DefaultIconButton extends StatelessWidget {
  final Function function;
  final String text;
  const DefaultIconButton({ super.key, required this.function, required this.text });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.symmetric( vertical: 10 ),
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => function.call(),
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.primaryColor.withValues( alpha: 0.1 ),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: theme.primaryColor,
            ),
          ),
        ),
        icon: Icon(
          Icons.add,
          color: theme.primaryColor,
        ),
        label: Text(
          FlutterI18n.translate(context, text),
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.primaryColor,
          ),
        ),
      ),
    );
  }
}
