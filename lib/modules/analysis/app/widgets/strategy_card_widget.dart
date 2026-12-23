import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/usecases/spending_distribution.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_formatter.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/// "Sua estratégia atual": the planned share of the revenue of each group (e.g. 50/30/20) and, in the
/// selected month, what was released out of the value it gives.
class StrategyCardWidget extends StatelessWidget {
  final SpendingDistribution distribution;
  final UserEntity user;
  final VoidCallback onEdit;
  const StrategyCardWidget({ super.key, required this.distribution, required this.user, required this.onEdit });

  /// "R$ 800,00 de R$ 1.000,00"; only the released value when the month has no revenue (there is no
  /// planned value yet). The symbol never wraps away from its number.
  String _progress( BuildContext context, int released, int planned ) {
    final value = _unbroken(released);
    if ( !distribution.hasRevenue ) {
      return value;
    }

    return FlutterI18n.translate(context, "pages.analysis.strategy.progress", translationParams: {
      "value": value,
      "planned": _unbroken(planned),
    });
  }

  String _unbroken( int amount ) => AnalysisFormatter.money(amount, user).replaceAll(" ", "\u00A0");

  @override
  Widget build(BuildContext context) {

    final colors = AppSemanticColors.of(context);
    final summary = distribution.summary;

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
              progress: _progress(context, summary.essentialSpent, distribution.essentialLimit),
              color: colors.essentialExpense,
            ),
          ),

          Expanded(
            child: _StrategyItemWidget(
              group: "non_essential",
              percentage: distribution.plannedNonEssential,
              progress: _progress(context, summary.nonEssentialSpent, distribution.nonEssentialLimit),
              color: colors.nonEssentialExpense,
            ),
          ),

          Expanded(
            child: _StrategyItemWidget(
              group: "investments",
              percentage: distribution.plannedInvestments,
              progress: summary.isInvestmentsMissing
                ? FlutterI18n.translate(context, "pages.analysis.strategy.unavailable")
                : _progress(context, summary.investments, distribution.investmentsLimit),
              color: colors.investment,
            ),
          ),

        ],
      ),
    );
  }
}

class _StrategyItemWidget extends StatelessWidget {
  final String group, progress;
  final int percentage;
  final Color color;
  const _StrategyItemWidget({ required this.group, required this.percentage, required this.progress, required this.color });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final name = FlutterI18n.translate(context, "pages.analysis.groups.$group");
    final percentageText = AnalysisFormatter.percentage(percentage);

    return Semantics(
      label: "$name, $percentageText, $progress",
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
            progress,
            style: theme.textTheme.bodySmall,
          ),

        ],
      ),
    );
  }
}
