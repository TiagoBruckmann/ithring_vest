import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/session.dart';

class AccountEntity extends Equatable {

  final String id, name, typeAccount, amount, oldBalance, father;
  final bool isDefault, isBlocked, isInvestmentAccount;
  final int investmentAmount, childrenAmount, totalAmount, decimalPlaces;
  final double qtdStock;
  final Icon icon;
  final String? coinAcronym, coinSymbol, thousandSeparator, decimalSeparator;
  final List<AccountEntity> investmentChildren, accountsChildren;

  AccountEntity({
    required this.name, required this.typeAccount,
    required this.amount, required this.oldBalance, required this.isDefault,
    required this.isBlocked, required this.isInvestmentAccount, required this.qtdStock, required this.icon,
    this.id = "", this.father = "", this.coinAcronym, this.coinSymbol, this.thousandSeparator,
    this.decimalSeparator, this.investmentAmount = 0, this.childrenAmount = 0, this.totalAmount = 0, this.decimalPlaces = 2,
    List<AccountEntity>? investmentChildren, List<AccountEntity>? accountsChildren,
  })  : investmentChildren = investmentChildren ?? [],
        accountsChildren = accountsChildren ?? [];

  const AccountEntity.empty()
      : id = "",
        name = "fields.father_account.hint",
        coinAcronym = "",
        coinSymbol = "",
        thousandSeparator = "",
        decimalSeparator = "",
        typeAccount = "",
        amount = "",
        oldBalance = "",
        father = "",
        isDefault = false,
        isBlocked = false,
        isInvestmentAccount = false,
        qtdStock = 0,
        icon = const FaIcon(FontAwesomeIcons.buildingColumns),
        investmentChildren = const [],
        accountsChildren = const [],
        investmentAmount = 0,
        childrenAmount = 0,
        totalAmount = 0,
        decimalPlaces = 2;

  factory AccountEntity.createAccount( String name, String amount, CoinEntity coin, TypeAccountEntity typeAccount, { bool isDefaultAccount = false, double qtdStock = 0, String father = "" }) {
    return AccountEntity(
      name: name,
      typeAccount: typeAccount.name,
      amount: amount,
      oldBalance: Session.coinFormatter.intToCoin(0, leftSymbol: coin.symbol, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator, decimalPlaces: coin.decimalPlaces),
      isDefault: isDefaultAccount,
      isInvestmentAccount: typeAccount.isInvestmentAccount,
      isBlocked: false,
      qtdStock: qtdStock,
      icon: typeAccount.icon ?? const FaIcon(FontAwesomeIcons.buildingColumns),
      coinAcronym: coin.acronym,
      coinSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
      decimalPlaces: coin.decimalPlaces,
      father: father,
    );
  }
  
  AccountEntity copyWith({
    String? name,
    CoinEntity? coin,
    String? typeAccount,
    bool? isDefault,
    bool? isInvestmentAccount,
    bool? isBlocked,
    int? amount,
    int? oldBalance,
    double? qtdStock,
    Icon? icon,
    String? father,
  }) {

    String parsedAmount = this.amount;
    if ( amount != null ) {
      parsedAmount = Session.coinFormatter.intToCoin(amount);
    }

    String parsedOldBalance = this.oldBalance;
    if ( oldBalance != null ) {
      parsedOldBalance = Session.coinFormatter.intToCoin(oldBalance);
    }

    return AccountEntity(
      id: id,
      name: name ?? this.name,
      father: father ?? this.father,
      coinAcronym: coin?.acronym ?? coinAcronym,
      coinSymbol: coin?.symbol ?? coinSymbol,
      thousandSeparator: coin?.thousandSeparator ?? thousandSeparator,
      decimalSeparator: coin?.decimalSeparator ?? decimalSeparator,
      decimalPlaces: coin?.decimalPlaces ?? decimalPlaces,
      typeAccount: typeAccount ?? this.typeAccount,
      isDefault: isDefault ?? this.isDefault,
      isBlocked: isBlocked ?? this.isBlocked,
      isInvestmentAccount: isInvestmentAccount ?? this.isInvestmentAccount,
      amount: parsedAmount,
      oldBalance: parsedOldBalance,
      qtdStock: qtdStock ?? this.qtdStock,
      icon: icon ?? this.icon,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "user_id": Session.user.id,
      "name": name,
      "coin_acronym": coinAcronym,
      "coin_symbol": coinSymbol,
      "thousand_separator": thousandSeparator,
      "decimal_separator": decimalSeparator,
      "decimal_places": decimalPlaces,
      "type_account": typeAccount,
      "is_default": isDefault,
      "is_blocked": isBlocked,
      "is_investment_account": isInvestmentAccount,
      "icon": icon.icon?.codePoint,
      "icon_font_family": icon.icon?.fontFamily,
      "icon_color": icon.color?.toARGB32(),
      "amount": Session.coinFormatter.maskToInt(amount),
      "old_balance": Session.coinFormatter.maskToInt(oldBalance),
      "qtd_stock": qtdStock,
      "father": father,
      "created_at": DateTime.now().toIso8601String(),
    };
  }

  Map<String, dynamic> updateJson() {
    return {
      "id": id,
      "amount": Session.coinFormatter.maskToInt(amount),
      "is_blocked": isBlocked,
      "qtd_stock": qtdStock,
      "updated_at": DateTime.now().toIso8601String(),
    };
  }

  @override
  String toString() => "AccountEntity($id, $name, qtd_investments: ${investmentChildren.length}, qtd_children: ${accountsChildren.length})";

  @override
  List<Object?> get props => [
    id, name, typeAccount, amount, oldBalance, father, isDefault, isBlocked, isInvestmentAccount, qtdStock,
    icon, coinAcronym, coinSymbol, thousandSeparator, decimalSeparator, investmentAmount, childrenAmount, totalAmount, decimalPlaces,
  ];

}
