import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/session.dart';

import 'coin_fixtures.dart';

/// Builds an account whose balance is informed in minor units (cents).
AccountEntity buildAccount({
  String id = "account",
  String father = "",
  int amount = 0,
  CoinEntity coin = brl,
  bool isInvestmentAccount = false,
  bool isDefault = false,
  bool isBlocked = false,
  String typeAccount = "default_type_account.checking_account",
}) {
  return AccountEntity(
    id: id,
    name: "name_$id",
    typeAccount: typeAccount,
    father: father,
    amount: Session.coinFormatter.intToCoin(amount, leftSymbol: coin.symbol, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator, decimalPlaces: coin.decimalPlaces),
    oldBalance: Session.coinFormatter.intToCoin(0, leftSymbol: coin.symbol, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator, decimalPlaces: coin.decimalPlaces),
    isDefault: isDefault,
    isBlocked: isBlocked,
    isInvestmentAccount: isInvestmentAccount,
    qtdStock: 0,
    hasRate: false,
    hasQtdStock: false,
    coinAcronym: coin.acronym,
    coinSymbol: coin.symbol,
    thousandSeparator: coin.thousandSeparator,
    decimalSeparator: coin.decimalSeparator,
    decimalPlaces: coin.decimalPlaces,
  );
}
