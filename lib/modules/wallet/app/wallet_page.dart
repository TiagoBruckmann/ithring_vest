import 'package:flutter/material.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/routes/paths/wallet_path.dart';
import 'package:ithring_vest/design_system/formatters/quote_formatter.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:ithring_vest/design_system/widgets/default_icon_button.dart';
import 'package:ithring_vest/design_system/widgets/exit_app_dialog.dart';
import 'package:ithring_vest/design_system/widgets/store_result_listener.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/credit_card_widget.dart';
import 'package:ithring_vest/modules/wallet/app/widgets/label_amount_row_widget.dart';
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
  final _quoteMobx = getIt<QuoteMobx>();

  @override
  void initState() {
    super.initState();
    _accountMobx.getAccounts();
    _cardMobx.getCards();
  }

  /// Rate of the account currency to the user's one (e.g. "1 USD = R$ 5,39").
  String _rateLabel( BuildContext context, AccountEntity account ) {
    final user = Session.user;
    final rate = _quoteMobx.snapshot.rate(account.coinAcronym ?? "", user.coinAcronym);
    if ( rate == null ) {
      return FlutterI18n.translate(context, "pages.wallet.accounts.no_quotation");
    }

    return QuoteFormatter.rateLabel(
      rate,
      leftSymbol: user.coinSymbol,
      thousandSeparator: user.thousandSeparator,
      decimalSeparator: user.decimalSeparator,
      decimalPlaces: user.decimalPlaces,
    );
  }
  
  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return StoreResultListener(
      select: () => _accountMobx.loadResult,
      child: StoreResultListener(
      select: () => _cardMobx.loadResult,
      child: Observer(
      builder: (context) {

        final accounts = _accountMobx.visibleAccounts;
        final isLoadingInactive = _accountMobx.showInactive && !_accountMobx.isInactiveLoaded;

        return VerifyConnectionWidget(
          popFunction: () => showExitAppDialog(context),
          canPop: false,
          keyAppBar: "pages.wallet.app_bar",
          fabFunction: () => Session.navigation.push(WalletPath().addAccount),
          actionWidgets: [

            PopupMenuButton<bool>(
              tooltip: FlutterI18n.translate(context, "pages.wallet.accounts.filter"),
              initialValue: _accountMobx.showInactive,
              onSelected: _accountMobx.setShowInactive,
              icon: const Icon(Icons.filter_list),
              itemBuilder: (context) => [

                CheckedPopupMenuItem<bool>(
                  value: false,
                  checked: !_accountMobx.showInactive,
                  child: Text(
                    FlutterI18n.translate(context, "pages.wallet.accounts.active_accounts"),
                  ),
                ),

                CheckedPopupMenuItem<bool>(
                  value: true,
                  checked: _accountMobx.showInactive,
                  child: Text(
                    FlutterI18n.translate(context, "pages.wallet.accounts.inactive_accounts"),
                  ),
                ),

              ],
            ),

          ],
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
                  function: () => Session.navigation.push(WalletPath().addCard),
                  text: "pages.wallet.credit_card.add_card",
                ),

                // CONTAS
                Padding(
                  padding: const EdgeInsets.only( top: 8, bottom: 5),
                  child: WalletSectionTitleWidget(
                    title: ( _accountMobx.showInactive )
                      ? "pages.wallet.accounts.inactive_accounts"
                      : "pages.wallet.accounts.title",
                    featureName: "pages.wallet.accounts.title",
                    qtdItems: accounts.length,
                  ),
                ),

                if ( isLoadingInactive )
                  const Padding(
                    padding: EdgeInsets.symmetric( vertical: 16 ),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),

                if ( !isLoadingInactive && _accountMobx.showInactive && accounts.isEmpty )
                  Padding(
                    padding: const EdgeInsets.symmetric( vertical: 16 ),
                    child: Center(
                      child: Text(
                        FlutterI18n.translate(context, "pages.wallet.accounts.empty_inactive"),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ),

                for ( final account in accounts )
                  Card(
                    margin: EdgeInsets.only( bottom: 5 ),
                    child: ExpansionTile(
                      enabled: account.hasChildren,
                      visualDensity: VisualDensity.compact,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [

                          IconButton(
                            tooltip: FlutterI18n.translate(context, "pages.wallet.accounts.upd_account"),
                            onPressed: () => Session.navigation.push(WalletPath().addAccount, object: account),
                            icon: const Icon(Icons.edit_outlined),
                          ),

                          if ( account.hasChildren )
                            const Icon(Icons.expand_more),

                        ],
                      ),
                      leading: Card(
                        color: AppIconWidget.colorOf(account.icon)?.withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric( vertical: 5, horizontal: 8 ),
                          child: AppIconWidget(icon: account.icon),
                        ),
                      ),
                      title: LabelAmountRowWidget(
                        label: account.name,
                        amount: account.formatAmount(account.totalAmount),
                        labelStyle: theme.textTheme.titleMedium,
                        amountStyle: theme.textTheme.titleMedium,
                      ),
                      subtitle: LabelAmountRowWidget(
                        label: FlutterI18n.translate(context, account.typeAccount),
                        amount: account.displayAmount,
                        labelStyle: theme.textTheme.bodyMedium,
                        amountStyle: theme.textTheme.bodyMedium,
                      ),
                      children: [

                        Divider(
                          indent: 16,
                          endIndent: 16,
                          thickness: 0.2,
                        ),

                        Visibility(
                          visible: account.accountsChildren.isNotEmpty,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB( 16, 0, 16, 5 ),
                            child: Row(
                              children: [

                                Text(
                                  FlutterI18n.translate(context, "pages.wallet.accounts.subaccount", translationParams: {"qtd": account.accountsChildren.length.toString()}),
                                  textAlign: TextAlign.start,
                                ),

                              ],
                            ),
                          ),
                        ),

                        for ( final child in account.accountsChildren )
                          ListTile(
                            onTap: () => Session.navigation.push(WalletPath().addAccount, object: child),
                            leading: Card(
                              color: AppIconWidget.colorOf(child.icon)?.withValues(alpha: 0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric( vertical: 5, horizontal: 8 ),
                                child: AppIconWidget(icon: child.icon),
                              ),
                            ),
                            title: LabelAmountRowWidget(
                              label: child.name,
                              amount: child.displayAmount,
                              labelStyle: theme.textTheme.titleMedium,
                              amountStyle: theme.textTheme.titleMedium,
                            ),
                            subtitle: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [

                                Text(
                                  FlutterI18n.translate(context, child.typeAccount),
                                  style: theme.textTheme.bodyMedium,
                                ),

                              ],
                            ),
                          ),

                        Visibility(
                          visible: account.investmentChildren.isNotEmpty,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB( 16, 0, 16, 5 ),
                            child: Row(
                              children: [

                                Text(
                                  FlutterI18n.translate(context, "pages.wallet.accounts.financial_assets", translationParams: {"qtd": account.investmentChildren.length.toString()}),
                                ),

                              ],
                            ),
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.symmetric( horizontal: 16 ),
                          child: Card(
                            color: Colors.transparent,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              children: [

                                for ( final child in account.investmentChildren )
                                  ListTile(
                                    onTap: () => Session.navigation.push(WalletPath().addAccount, object: child),
                                    shape: LinearBorder.bottom(
                                      side: BorderSide(
                                        color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                                      ),
                                      size: 0.9
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    leading: Card(
                                      color: AppIconWidget.colorOf(child.icon)?.withValues(alpha: 0.3),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric( vertical: 12, horizontal: 10 ),
                                        child: AppIconWidget(icon: child.icon),
                                      ),
                                    ),
                                    title: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [

                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          spacing: 5,
                                          children: [

                                            Flexible(
                                              child: Text(
                                                child.name,
                                                style: theme.textTheme.titleMedium,
                                              ),
                                            ),

                                          ],
                                        ),

                                        Padding(
                                          padding: const EdgeInsets.symmetric( vertical: 1 ),
                                          child: LabelAmountRowWidget(
                                            label: FlutterI18n.translate(context, child.typeAccount),
                                            amount: child.displayAmount,
                                            labelStyle: theme.textTheme.bodyMedium,
                                            amountStyle: theme.textTheme.titleMedium,
                                          ),
                                        ),

                                        Visibility(
                                          visible: child.qtdStock > 0,
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            spacing: 5,
                                            children: [

                                              Flexible(
                                                flex: 2,
                                                child: Text(
                                                  FlutterI18n.translate(
                                                    context,
                                                    child.isCrypto ? "pages.wallet.accounts.quantity" : "pages.wallet.accounts.quotas",
                                                    translationParams: {"qtd": QuoteFormatter.quantity(child.qtdStock)},
                                                  ),
                                                  style: theme.textTheme.bodyMedium,
                                                ),
                                              ),

                                            ],
                                          ),
                                        ),

                                        // With a price, the main value is the market one; the typed balance is what was invested.
                                        if ( child.marketAmountInCents != null )
                                          LabelAmountRowWidget(
                                            label: FlutterI18n.translate(context, "pages.wallet.accounts.invested"),
                                            amount: child.amount,
                                            labelStyle: theme.textTheme.bodyMedium,
                                            amountStyle: theme.textTheme.bodyMedium,
                                          ),

                                        Visibility(
                                          visible: child.coinAcronym != Session.user.coinAcronym,
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            spacing: 5,
                                            children: [

                                              Flexible(
                                                flex: 2,
                                                child: Text(
                                                  FlutterI18n.translate(context, "pages.wallet.accounts.exchange_rate"),
                                                  style: theme.textTheme.bodyMedium,
                                                ),
                                              ),

                                              Flexible(
                                                flex: 2,
                                                child: Text(
                                                  _rateLabel(context, child),
                                                  style: theme.textTheme.bodyMedium,
                                                ),
                                              ),

                                            ],
                                          ),
                                        ),

                                      ],
                                    ),
                                  ),

                              ],
                            ),
                          ),
                        ),

                      ],
                    ),
                  ),

              ],
            ),
          ),
        );

      },
      ),
      ),
    );
  }
}
