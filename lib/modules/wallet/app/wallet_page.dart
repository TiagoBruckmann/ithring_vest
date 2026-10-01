import 'package:flutter/material.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:ithring_vest/design_system/widgets/default_icon_button.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/credit_card_widget.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/wallet_section_title_widget.dart';
import 'package:ithring_vest/session.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {

  final _accountMobx = getIt<AccountMobx>();
  final _cardMobx = getIt<CardMobx>();

  @override
  void initState() {
    super.initState();
    _cardMobx.getCards();
  }
  
  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Observer(
      builder: (context) {

        return VerifyConnectionWidget(
          keyAppBar: "pages.wallet.app_bar",
          bottomNavigationBar: BottomNavigationBarWidget(
            selectedIndex: 3,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Padding(
                  padding: const EdgeInsets.only( bottom: 10 ),
                  child: Text(
                    FlutterI18n.translate(context, "pages.wallet.subtitle"),
                    style: theme.textTheme.titleSmall,
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only( top: 8, bottom: 5),
                  child: WalletSectionTitleWidget(
                    title: "pages.wallet.credit_card.title",
                    featureName: "pages.wallet.credit_card.cards",
                    qtdItems: _cardMobx.cardsList.length,
                  ),
                ),

                // CARTOES
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 10,
                    children: [

                      for ( final card in _cardMobx.cardsList )
                        CreditCardWidget(card: card),

                    ],
                  ),
                ),

                DefaultIconButton(
                  function: () {},
                  text: "pages.wallet.credit_card.add_card",
                ),

                // CONTAS
                Padding(
                  padding: const EdgeInsets.only( top: 8, bottom: 5),
                  child: WalletSectionTitleWidget(
                    title: "pages.wallet.accounts.title",
                    featureName: "pages.wallet.accounts.title",
                    qtdItems: _accountMobx.accountList.length,
                  ),
                ),

                for ( final account in _accountMobx.accountList )
                  Card(
                    child: ExpansionTile(
                      enabled: account.accountsChildren.isNotEmpty,
                      visualDensity: VisualDensity.compact,
                      leading: Card(
                        color: account.icon.color!.withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric( vertical: 5, horizontal: 8 ),
                          child: account.icon,
                        ),
                      ),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [

                          Text(
                            account.name,
                            style: theme.textTheme.titleMedium,
                          ),

                          Text(
                            account.amount,
                            style: theme.textTheme.titleMedium,
                          ),

                        ],
                      ),
                      subtitle: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [

                          Text(
                            FlutterI18n.translate(context, account.typeAccount),
                            style: theme.textTheme.bodyMedium,
                          ),

                          Text(
                            Session.coinFormatter.doubleToCoin(account.totalAmount),
                            style: theme.textTheme.bodyMedium,
                          ),

                        ],
                      ),
                    ),
                  ),

              ],
            ),
          ),
        );

      },
    );
  }
}
