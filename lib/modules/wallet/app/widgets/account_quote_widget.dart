import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/design_system/formatters/quote_formatter.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/label_amount_row_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Current quotations of an [account]: the price of one unit of its crypto (in the account
/// currency) and the rate of its currency to the user's one. Shows nothing when the account
/// needs no quotation; a missing quotation is shown as unavailable.
class AccountQuoteWidget extends StatelessWidget {
  const AccountQuoteWidget({ super.key, required this.account, required this.quotes, this.style });

  final AccountEntity account;
  final QuoteSnapshot quotes;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {

    final user = Session.user;
    final accountCoin = ( account.coinAcronym ?? "" ).trim();
    final ticker = ( account.cryptoTicker ?? "" ).trim();
    final hasOtherCoin = accountCoin.isNotEmpty && accountCoin != user.coinAcronym.trim();
    final unavailable = FlutterI18n.translate(context, "pages.wallet.accounts.no_quotation");

    if ( !account.isCrypto && !hasOtherCoin ) {
      return const SizedBox.shrink();
    }

    final cryptoPrice = quotes.cryptoPrice(ticker, accountCoin);
    final rate = quotes.rate(accountCoin, user.coinAcronym);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        if ( account.isCrypto )
          LabelAmountRowWidget(
            label: FlutterI18n.translate(context, "pages.wallet.accounts.crypto_price"),
            amount: ( cryptoPrice == null )
              ? unavailable
              : QuoteFormatter.cryptoPriceLabel(
                  cryptoPrice,
                  leftSymbol: account.coinSymbol ?? "",
                  thousandSeparator: account.thousandSeparator ?? "",
                  decimalSeparator: account.decimalSeparator ?? "",
                  decimalPlaces: account.decimalPlaces,
                ),
            labelStyle: style,
            amountStyle: style,
          ),

        if ( hasOtherCoin )
          LabelAmountRowWidget(
            label: FlutterI18n.translate(context, "pages.wallet.accounts.exchange_rate"),
            amount: ( rate == null )
              ? unavailable
              : QuoteFormatter.rateLabel(
                  rate,
                  leftSymbol: user.coinSymbol,
                  thousandSeparator: user.thousandSeparator,
                  decimalSeparator: user.decimalSeparator,
                  decimalPlaces: user.decimalPlaces,
                ),
            labelStyle: style,
            amountStyle: style,
          ),

      ],
    );
  }
}
