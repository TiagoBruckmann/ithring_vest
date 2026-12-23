import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

class WalletSectionTitleWidget extends StatelessWidget {
  final String title;
  final String featureName;
  final int qtdItems;
  const WalletSectionTitleWidget({ super.key, required this.title, required this.featureName, required this.qtdItems });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Row(
      children: [

        Text(
          FlutterI18n.translate(context, title),
          style: theme.textTheme.bodyLarge,
        ),

        Padding(
          padding: const EdgeInsets.only( left: 15 ),
          child: Card(
            color: theme.primaryColor.withValues(alpha: 0.3),
            shape: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: theme.primaryColor.withValues(alpha: 0.5),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric( horizontal: 5 ),
              child: Text(
                "$qtdItems ${FlutterI18n.translate(context, featureName).toLowerCase()}",
                style: theme.textTheme.bodyMedium!.apply(
                  color: theme.primaryColor,
                ),
              ),
            ),
          ),
        ),

      ],
    );
  }
}
