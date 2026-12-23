import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/usecases/release_balance_calculator.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// "Balance after the release": the account balance (or the available card limit for credit)
/// updated while the amount is typed. A negative result is allowed, with a warning.
class ReleaseBalancePreviewWidget extends StatelessWidget {
  final ReleaseTypeEnum type;
  final InvestmentOperationEnum operation;
  final MoneyMaskedTextController amountController;
  final CoinEntity coin;
  final Color color;
  final AccountEntity? account;
  final CardEntity? card;

  /// What undoing the release being edited gives back (zero for a new release).
  final int restoredAmount;
  const ReleaseBalancePreviewWidget({
    super.key,
    required this.type,
    this.operation = InvestmentOperationEnum.buy,
    required this.amountController,
    required this.coin,
    required this.color,
    this.account,
    this.card,
    this.restoredAmount = 0,
  });

  @override
  Widget build(BuildContext context) {

    return ListenableBuilder(
      listenable: amountController,
      builder: ( context, _ ) {

        final amount = Session.coinFormatter.maskToInt(
          amountController.text,
          thousandSeparator: coin.thousandSeparator,
          decimalSeparator: coin.decimalSeparator,
        );

        final balance = ReleaseBalanceCalculator.balanceAfter(type: type, amount: amount, account: account, card: card, operation: operation, restoredAmount: restoredAmount);
        if ( balance == null ) {
          return const SizedBox.shrink();
        }

        return _PreviewCard(
          title: "pages.releases.balance_after.${( card != null && type.isExpense ) ? "credit" : type.name}",
          warning: ( balance < 0 ) ? "pages.releases.${( card != null && type.isExpense ) ? "limit_warning" : "negative_warning"}" : null,
          value: Session.coinFormatter.intToCoin(
            balance,
            leftSymbol: coin.symbol,
            thousandSeparator: coin.thousandSeparator,
            decimalSeparator: coin.decimalSeparator,
            decimalPlaces: coin.decimalPlaces,
          ),
          color: ( balance < 0 ) ? AppSemanticColors.of(context).expense : color,
        );

      },
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final String title;
  final String? warning;
  final String value;
  final Color color;
  const _PreviewCard({ required this.title, required this.value, required this.color, this.warning });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final warning = this.warning;

    return Semantics(
      container: true,
      label: "${FlutterI18n.translate(context, title)}: $value",
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppSemanticColors.of(context).subtleBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [

            Text(
              FlutterI18n.translate(context, title),
              style: theme.textTheme.bodyMedium,
            ),

            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text(
              FlutterI18n.translate(context, warning ?? "pages.releases.balance_after_info"),
              style: theme.textTheme.bodySmall?.copyWith(
                color: ( warning == null ) ? null : color,
              ),
            ),

          ],
        ),
      ),
    );
  }
}
