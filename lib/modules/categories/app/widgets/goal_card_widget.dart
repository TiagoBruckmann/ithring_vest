import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// One goal: progress of the accumulated value (from the linked account) towards the target.
/// [accumulated] null means the account is inactive or has no quotation.
class GoalCardWidget extends StatelessWidget {
  final GoalEntity goal;
  final String accountName;
  final int? accumulated;

  /// Progress in basis points (0–10000).
  final int progress;
  final VoidCallback onTap;
  const GoalCardWidget({ super.key, required this.goal, required this.accountName, required this.accumulated, required this.progress, required this.onTap });

  String _money( int value ) {
    return Session.coinFormatter.intToCoin(
      value,
      leftSymbol: goal.coinSymbol,
      thousandSeparator: goal.thousandSeparator,
      decimalSeparator: goal.decimalSeparator,
      decimalPlaces: goal.decimalPlaces,
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final value = accumulated;
    final deadline = goal.deadline;
    final localizations = MaterialLocalizations.of(context);
    final percentage = Session.coinFormatter.intToPercentage(progress, precision: 0);

    return Card(
      margin: const EdgeInsets.only( bottom: 12 ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [

              Row(
                spacing: 8,
                children: [

                  Expanded(
                    child: Text(
                      goal.name,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),

                  Text(
                    FlutterI18n.translate(context, "pages.goals.importance.${goal.importance.key}"),
                    style: theme.textTheme.labelMedium?.copyWith(color: colors.pillarPlanning),
                  ),

                ],
              ),

              Text(
                accountName,
                style: theme.textTheme.bodySmall,
              ),

              Semantics(
                label: FlutterI18n.translate(context, "pages.goals.progress_semantics", translationParams: { "progress": percentage }),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress / 10000,
                    minHeight: 5,
                    color: colors.pillarPlanning,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
              ),

              Text(
                ( value == null )
                  ? FlutterI18n.translate(context, "pages.goals.unavailable", translationParams: { "target": _money(goal.targetAmount) })
                  : FlutterI18n.translate(context, "pages.goals.amounts", translationParams: {
                      "accumulated": _money(value),
                      "target": _money(goal.targetAmount),
                      "progress": percentage,
                    }),
                style: theme.textTheme.bodyMedium,
              ),

              if ( deadline != null )
                Text(
                  FlutterI18n.translate(context, "pages.goals.deadline_value", translationParams: { "date": localizations.formatShortDate(deadline.toLocal()) }),
                  style: theme.textTheme.bodySmall,
                ),

              if ( goal.hasMonthlyContribution )
                Text(
                  FlutterI18n.translate(context, "pages.goals.contribution_value", translationParams: { "value": _money(goal.monthlyContribution) }),
                  style: theme.textTheme.bodySmall,
                ),

            ],
          ),
        ),
      ),
    );
  }
}
