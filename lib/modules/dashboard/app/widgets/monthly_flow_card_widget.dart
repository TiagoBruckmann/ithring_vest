import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/enums/monthly_flow_type_enum.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class MonthlyFlowCardWidget extends StatelessWidget {
  final String title;

  /// Value in minor units, in the user's currency.
  final int amount;
  final bool isHidden;
  final MonthlyFlowTypeEnum monthlyFlowTypeEnum;
  const MonthlyFlowCardWidget({ super.key, required this.title, required this.amount, required this.monthlyFlowTypeEnum, this.isHidden = false });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final translatedTitle = FlutterI18n.translate(context, title);
    final value = isHidden ? "••••••" : Session.coinFormatter.intToCoin(amount);

    return Semantics(
      label: "$translatedTitle: $value",
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: theme.canvasColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [

            Padding(
              padding: const EdgeInsets.only( bottom: 5 ),
              child: Text(
                translatedTitle.toUpperCase(),
                style: theme.textTheme.titleSmall,
              ),
            ),

            Text(
              value,
              style: theme.textTheme.titleMedium?.apply(
                color: ( monthlyFlowTypeEnum == MonthlyFlowTypeEnum.revenues )
                    ? theme.primaryColor
                    : ( monthlyFlowTypeEnum == MonthlyFlowTypeEnum.expenses )
                    ? theme.colorScheme.error
                    : theme.colorScheme.secondary,
              ),
            ),

          ],
        ),
      ),
    );
  }
}
