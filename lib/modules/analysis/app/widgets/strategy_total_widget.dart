import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_formatter.dart';
import 'package:material_ui/material_ui.dart';

/// Sum of the three groups: the strategy is saved only when it is 100%.
class StrategyTotalWidget extends StatelessWidget {
  final UserFinancialBalanceEntity balance;
  const StrategyTotalWidget({ super.key, required this.balance });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final color = ( balance.isComplete ) ? colors.revenue : colors.expense;
    final label = FlutterI18n.translate(context, "pages.financial_strategy.total");
    final total = AnalysisFormatter.percentage(( balance.sum * 100 ).round());

    return Semantics(
      label: "$label, $total",
      liveRegion: true,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [

          Row(
            children: [

              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),

              Text(
                total,
                style: theme.textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),

            ],
          ),

          if ( !balance.isComplete )
            Text(
              FlutterI18n.translate(context, "pages.financial_strategy.total_error"),
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),

        ],
      ),
    );
  }
}
