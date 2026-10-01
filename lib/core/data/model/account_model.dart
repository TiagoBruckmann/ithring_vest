import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/session.dart';

class AccountModel extends AccountEntity with Equatable {
  AccountModel({ required super.id, required super.name, required super.typeAccount, required super.father, required super.isDefault, required super.isBlocked, required super.isInvestmentAccount, required super.amount, required super.oldBalance, required super.qtdStock, required super.icon, super.coinSymbol, super.thousandSeparator, super.decimalSeparator, super.investmentAmount, super.childrenAmount, super.totalAmount });

  factory AccountModel.fromJson( Map<String, dynamic> json ) {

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
      amount: Session.fieldsFormatter.moneyController(json["amount"] as double, leftSymbol: coinSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator).text,
      oldBalance: Session.fieldsFormatter.moneyController(json["old_balance"] as double, leftSymbol: coinSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator).text,
      qtdStock: json["qtd_stock"] as double,
      icon: Session.utils.buildIconFromApi(json["icon"] as int, json["icon_color"] as int, json["icon_font_family"] as String),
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
      coinSymbol: entity.coinSymbol,
      thousandSeparator: entity.thousandSeparator,
      decimalSeparator: entity.decimalSeparator,
    );
  }

  AccountModel copyModelWith({
    double? investmentAmount,
    double? childrenAmount,
    double? totalAmount,
  }) {
    return AccountModel(
      id: id,
      name: name,
      father: father,
      coinSymbol: coinSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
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
    );
  }
  
}
