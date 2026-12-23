import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_formatter.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/// "Sua estratégia atual": the planned share of the revenue of each group (e.g. 50/30/20) and the
/// limit it gives in the selected month.
class StrategyCardWidget extends StatelessWidget {
  final SpendingDistribution distribution;
  final UserEntity user;
  final VoidCallback onEdit;
  const StrategyCardWidget({ super.key, required this.distribution, required this.user, required this.onEdit });

  @override
  Widget build(BuildContext context) {

    final colors = AppSemanticColors.of(context);

    return AnalysisSectionCardWidget(
      title: "pages.analysis.strategy.title",
      trailing: TextButton(
        onPressed: onEdit,
        child: Text(
          FlutterI18n.translate(context, "pages.analysis.strategy.edit"),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [

          Expanded(
            child: _StrategyItemWidget(
              group: "essential",
              percentage: distribution.plannedEssential,
              limit: AnalysisFormatter.money(distribution.essentialLimit, user),
              color: colors.essentialExpense,
            ),
          ),

          Expanded(
            child: _StrategyItemWidget(
              group: "non_essential",
              percentage: distribution.plannedNonEssential,
              limit: AnalysisFormatter.money(distribution.nonEssentialLimit, user),
              color: colors.nonEssentialExpense,
            ),
          ),

          Expanded(
            child: _StrategyItemWidget(
              group: "investments",
              percentage: distribution.plannedInvestments,
              limit: AnalysisFormatter.money(distribution.investmentsLimit, user),
              color: colors.investment,
            ),
          ),

        ],
      ),
    );
  }
}

class _StrategyItemWidget extends StatelessWidget {
  final String group, limit;
  final int percentage;
  final Color color;
  const _StrategyItemWidget({ required this.group, required this.percentage, required this.limit, required this.color });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final name = FlutterI18n.translate(context, "pages.analysis.groups.$group");
    final limitText = FlutterI18n.translate(context, "pages.analysis.strategy.limit", translationParams: {"value": limit});
    final percentageText = AnalysisFormatter.percentage(percentage);

    return Semantics(
      label: "$name, $percentageText, $limitText",
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          FittedBox(
            child: Text(
              percentageText,
              style: theme.textTheme.headlineSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ),

          Text(
            name,
            style: theme.textTheme.titleSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          Text(
            limitText,
            style: theme.textTheme.bodySmall,
          ),

        ],
      ),
    );
  }
}
