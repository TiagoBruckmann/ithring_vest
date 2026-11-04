import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/session.dart';

class AccountModel extends AccountEntity with Equatable {
  AccountModel({ required super.id, required super.name, required super.typeAccount, required super.father, required super.isDefault, required super.isBlocked, required super.isInvestmentAccount, required super.amount, required super.oldBalance, required super.qtdStock, required super.icon, super.coinAcronym, super.coinSymbol, super.thousandSeparator, super.decimalSeparator, super.decimalPlaces, super.investmentAmount, super.childrenAmount, super.totalAmount, super.investmentChildren, super.accountsChildren });

  factory AccountModel.fromJson( Map<String, dynamic> json ) {

    final decimalPlaces = json["decimal_places"] as int;
    final coinSymbol = json["coin_symbol"] as String;
    final thousandSeparator = json["thousand_separator"] as String;
    final decimalSeparator = json["decimal_separator"] as String;

    return AccountModel(
      id: json["id"] as String,
      name: json["name"] as String,
      father: json["father"] as String,
      typeAccount: json["type_account"] as String,
      isDefault: json["is_default"] as bool,
      isBlocked: json["is_blocked"] as bool,
      isInvestmentAccount: json["is_investment_account"] as bool,
      amount: Session.coinFormatter.intToCoin(json["amount"] as int, leftSymbol: coinSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator, decimalPlaces: decimalPlaces),
      oldBalance: Session.coinFormatter.intToCoin(json["old_balance"] as int, leftSymbol: coinSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator, decimalPlaces: decimalPlaces),
      qtdStock: json["qtd_stock"] as double,
      icon: Session.utils.buildIconFromApi(json["icon"] as int, json["icon_color"] as int, json["icon_font_family"] as String),
      coinAcronym: json["coin_acronym"] as String,
      decimalPlaces: decimalPlaces,
    );
  }

  factory AccountModel.fromEntity( AccountEntity entity ) {
    String id = entity.id;
    if ( id.trim().isEmpty ) {
      id = Session.utils.getRandomString(20);
    }

    return AccountModel(
      id: id,
      name: entity.name,
      father: entity.father,
      typeAccount: entity.typeAccount,
      isDefault: entity.isDefault,
      isBlocked: entity.isBlocked,
      isInvestmentAccount: entity.isInvestmentAccount,
      amount: entity.amount,
      oldBalance: entity.oldBalance,
      qtdStock: entity.qtdStock,
      icon: entity.icon,
      coinAcronym: entity.coinAcronym,
      coinSymbol: entity.coinSymbol,
      thousandSeparator: entity.thousandSeparator,
      decimalSeparator: entity.decimalSeparator,
      decimalPlaces: entity.decimalPlaces,
    );
  }

  AccountModel copyModelWith({
    int? investmentAmount,
    int? childrenAmount,
    int? totalAmount,
    List<AccountEntity>? investmentChildren,
    List<AccountEntity>? accountsChildren,
  }) {
    return AccountModel(
      id: id,
      name: name,
      father: father,
      coinAcronym: coinAcronym,
      coinSymbol: coinSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      decimalPlaces: decimalPlaces,
      typeAccount: typeAccount,
      isDefault: isDefault,
      isBlocked: isBlocked,
      isInvestmentAccount: isInvestmentAccount,
      amount: amount,
      oldBalance: oldBalance,
      qtdStock: qtdStock,
      icon: icon,
      investmentAmount: investmentAmount ?? this.investmentAmount,
      childrenAmount: childrenAmount ?? this.childrenAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      investmentChildren: investmentChildren ?? this.investmentChildren,
      accountsChildren: accountsChildren ?? this.accountsChildren,
    );
  }
  
}
