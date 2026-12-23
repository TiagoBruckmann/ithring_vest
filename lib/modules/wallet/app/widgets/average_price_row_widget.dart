import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/usecases/investment_calculator.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/label_amount_row_widget.dart';
import 'package:material_ui/material_ui.dart';

/// Average price of an [asset] moved by quantity (invested value / quantity), calculated at
/// runtime and never persisted. Shows nothing without quantity.
class AveragePriceRowWidget extends StatelessWidget {
  const AveragePriceRowWidget({ super.key, required this.asset, this.style });

  final AccountEntity asset;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {

    final price = InvestmentCalculator.averagePrice(InvestmentPosition(amount: asset.amountInCents, quantity: asset.qtdStock));
    if ( price == null ) {
      return const SizedBox.shrink();
    }

    return LabelAmountRowWidget(
      label: FlutterI18n.translate(context, "pages.wallet.accounts.average_price"),
      amount: asset.formatAmount(price),
      labelStyle: style,
      amountStyle: style,
    );
  }
}
