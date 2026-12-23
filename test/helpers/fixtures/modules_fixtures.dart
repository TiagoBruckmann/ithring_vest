import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import 'coin_fixtures.dart';

const List<CoinEntity> sampleCoins = [brl, usd];

IconEntity materialIcon( IconData icon, { int? color } ) {
  return IconEntity(codePoint: icon.codePoint, fontFamily: "MaterialIcons", color: color);
}

String _money( int cents, CoinEntity coin ) {
  return Session.coinFormatter.intToCoin(
    cents,
    leftSymbol: coin.symbol,
    thousandSeparator: coin.thousandSeparator,
    decimalSeparator: coin.decimalSeparator,
    decimalPlaces: coin.decimalPlaces,
  );
}

/// Account with the balance informed in minor units (value x 100) in the [coin] currency.
AccountEntity sampleAccount({
  String id = "checking",
  String name = "Nubank",
  String father = "",
  int amount = 150000,
  CoinEntity coin = brl,
  String typeAccount = "default_type_account.checking_account",
  bool isDefault = false,
  bool isInvestmentAccount = false,
  bool isBlocked = false,
  double qtdStock = 0,
  bool hasQtdStock = false,
  IconEntity? icon,
  bool hasIcon = true,
} ) {
  return AccountEntity(
    id: id,
    name: name,
    typeAccount: typeAccount,
    father: father,
    amount: _money(amount, coin),
    oldBalance: _money(0, coin),
    isDefault: isDefault,
    isBlocked: isBlocked,
    isInvestmentAccount: isInvestmentAccount,
    qtdStock: qtdStock,
    hasRate: false,
    hasQtdStock: hasQtdStock,
    icon: hasIcon ? ( icon ?? materialIcon(Icons.account_balance, color: 0xFF8A05BE) ) : null,
    coinAcronym: coin.acronym,
    coinSymbol: coin.symbol,
    thousandSeparator: coin.thousandSeparator,
    decimalSeparator: coin.decimalSeparator,
    decimalPlaces: coin.decimalPlaces,
  );
}

/// Wallet hierarchy built by the real [AccountAggregator]:
/// - "Nubank" (BRL, main) with a BRL savings child and a USD stock child (investment, 10 quotas);
/// - "Inter" (BRL) independent, without children;
/// - "Avenue" (USD) independent.
List<AccountEntity> sampleWalletAccounts() {
  return const AccountAggregator().buildHierarchy([
    sampleAccount(isDefault: true),
    sampleAccount(id: "savings", name: "Caixinha", father: "checking", amount: 50000, typeAccount: "default_type_account.emergency_reserve", icon: materialIcon(Icons.savings)),
    sampleAccount(id: "stock", name: "AAPL", father: "checking", amount: 120050, coin: usd, typeAccount: "default_type_account.stock", isInvestmentAccount: true, qtdStock: 10, icon: materialIcon(Icons.show_chart)),
    sampleAccount(id: "inter", name: "Inter", amount: 30000, icon: materialIcon(Icons.account_balance_wallet, color: 0xFFFF7A00)),
    sampleAccount(id: "avenue", name: "Avenue", amount: 99999, coin: usd, hasIcon: false),
  ]);
}

CardEntity sampleCard({
  String id = "card",
  String name = "Nubank Roxinho",
  int limit = 500000,
  int spent = 125000,
  bool isActive = true,
  CoinEntity coin = brl,
  int closedDate = 3,
  int dueDate = 10,
} ) {
  return CardEntity(
    id: id,
    name: name,
    accountId: "checking",
    coinAcronym: coin.acronym,
    coinSymbol: coin.symbol,
    thousandSeparator: coin.thousandSeparator,
    decimalSeparator: coin.decimalSeparator,
    decimalPlaces: coin.decimalPlaces,
    instatementAmount: _money(0, coin),
    valueLimit: _money(limit, coin),
    valueSpent: _money(spent, coin),
    percentage: "0",
    closedDate: closedDate,
    dueDate: dueDate,
    isActive: isActive,
  );
}

List<TypeAccountEntity> sampleTypeAccounts() {
  return [
    TypeAccountEntity(id: "checking", name: "default_type_account.checking_account", decimalPlaces: 2, icon: materialIcon(Icons.account_balance)),
    TypeAccountEntity(id: "stock", name: "default_type_account.stock", decimalPlaces: 2, isInvestmentAccount: true, icon: materialIcon(Icons.show_chart)),
  ];
}

/// Default categories (no currency of their own), as they come from `default_categories`.
List<CategoryEntity> sampleDefaultCategories({ bool selected = false }) {
  return [
    CategoryEntity("salary", "default_categories.salary", materialIcon(Icons.payments), true, false, 0, 0, 0, 2, isSelected: selected),
    CategoryEntity("house", "default_categories.house", materialIcon(Icons.home), false, true, 0, 0, 0, 2, isSelected: selected),
    CategoryEntity("market", "default_categories.market_and_food", null, false, true, 0, 0, 0, 2),
    CategoryEntity("leisure", "default_categories.miscellaneous", materialIcon(Icons.celebration), false, false, 0, 0, 0, 2),
  ];
}

/// User categories with the currency copied from `coins` (one of them in USD).
List<CategoryEntity> sampleUserCategories() {
  return [
    CategoryEntity("salary", "default_categories.salary", materialIcon(Icons.payments), true, false, 800000, 800000, 0, 2, coinAcronym: "BRL", coinSymbol: "R\$", thousandSeparator: ".", decimalSeparator: ","),
    CategoryEntity("house", "default_categories.house", materialIcon(Icons.home), false, true, 250000, 180000, 0, 2, coinAcronym: "BRL", coinSymbol: "R\$", thousandSeparator: ".", decimalSeparator: ","),
    CategoryEntity("travel", "default_categories.travel", null, false, false, 50000, 20000, 0, 2, isDefaultCoin: false, coinAcronym: "USD", coinSymbol: "\$", thousandSeparator: ",", decimalSeparator: "."),
  ];
}
