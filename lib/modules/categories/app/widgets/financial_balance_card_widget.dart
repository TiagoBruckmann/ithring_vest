import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:material_ui/material_ui.dart';

/// Shortcut to the financial health details, showing the user's budget split (e.g. 50/30/20).
class FinancialBalanceCardWidget extends StatelessWidget {
  final UserFinancialBalanceEntity financialBalance;
  final VoidCallback onTap;
  const FinancialBalanceCardWidget({ super.key, required this.financialBalance, required this.onTap });

  String _share( num value ) => ( value % 1 == 0 ) ? value.toInt().toString() : value.toString();

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    final split = [
      financialBalance.essentialExpenses,
      financialBalance.nonEssentialExpenses,
      financialBalance.investments,
    ].map(_share).join("/");

    return Card(
      color: theme.primaryColor.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.primaryColor.withValues(alpha: 0.6),
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric( horizontal: 12, vertical: 6 ),
        leading: CircleAvatar(
          backgroundColor: theme.primaryColor.withValues(alpha: 0.15),
          child: Icon(
            Icons.track_changes,
            color: theme.primaryColor,
          ),
        ),
        title: Text(
          FlutterI18n.translate(context, "pages.categories.financial_balance.title"),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          FlutterI18n.translate(context, "pages.categories.financial_balance.subtitle", translationParams: {"split": split}),
          style: theme.textTheme.bodyMedium,
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
