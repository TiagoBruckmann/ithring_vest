import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/session.dart';

import 'coin_fixtures.dart';

const testIcon = IconEntity( codePoint: 0xe0b0, fontFamily: "MaterialIcons", color: 0xFF00FF00 );

/// Builds a card whose limit and spent values are informed in minor units (cents).
CardEntity buildCard({
  String id = "card",
  String accountId = "account",
  int valueLimit = 100000,
  int valueSpent = 25000,
  int instatementAmount = 0,
  int closedDate = 3,
  int dueDate = 10,
  bool isActive = true,
  CoinEntity coin = brl,
}) {
  String format( int value ) {
    return Session.coinFormatter.intToCoin(value, leftSymbol: coin.symbol, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator, decimalPlaces: coin.decimalPlaces);
  }

  return CardEntity(
    id: id,
    name: "name_$id",
    accountId: accountId,
    coinAcronym: coin.acronym,
    coinSymbol: coin.symbol,
    thousandSeparator: coin.thousandSeparator,
    decimalSeparator: coin.decimalSeparator,
    instatementAmount: format(instatementAmount),
    valueLimit: format(valueLimit),
    valueSpent: format(valueSpent),
    percentage: "0.00%",
    closedDate: closedDate,
    dueDate: dueDate,
    isActive: isActive,
    decimalPlaces: coin.decimalPlaces,
  );
}

/// Builds a category with values in minor units. [coin] null means a default category without currency.
CategoryEntity buildCategory({
  String id = "category",
  bool isRevenue = false,
  bool isEssentialExpense = true,
  int valueLimit = 50000,
  int valueSpent = 10000,
  CoinEntity? coin = brl,
}) {
  return CategoryEntity(
    id,
    "name_$id",
    testIcon,
    isRevenue,
    isEssentialExpense,
    valueLimit,
    valueSpent,
    0,
    coin?.decimalPlaces ?? 2,
    coinAcronym: coin?.acronym,
    coinSymbol: coin?.symbol ?? "",
    thousandSeparator: coin?.thousandSeparator ?? "",
    decimalSeparator: coin?.decimalSeparator ?? "",
  );
}

TypeAccountEntity buildTypeAccount({
  String id = "checking",
  String name = "default_type_account.checking_account",
  bool isSelected = false,
  bool isInvestmentAccount = false,
}) {
  return TypeAccountEntity(
    id: id,
    name: name,
    decimalPlaces: 2,
    isSelected: isSelected,
    isInvestmentAccount: isInvestmentAccount,
    icon: testIcon,
    rate: 150,
  );
}
