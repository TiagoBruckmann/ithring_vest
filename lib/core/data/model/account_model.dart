import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/data/model/icon_model.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/session.dart';

class AccountModel extends AccountEntity with Equatable {
  AccountModel({ required super.id, required super.name, required super.typeAccount, required super.father, required super.isDefault, required super.isBlocked, required super.isInvestmentAccount, required super.amount, required super.oldBalance, required super.qtdStock, required super.hasRate, required super.hasQtdStock, super.icon, super.coinAcronym, super.coinSymbol, super.thousandSeparator, super.decimalSeparator, super.decimalPlaces, super.investmentAmount, super.childrenAmount, super.totalAmount, super.rate, super.investmentChildren, super.accountsChildren, super.cryptoTicker, super.ticker });

  /// Currency fields are required: an account without them is a corrupted document.
  factory AccountModel.fromJson( Map<String, dynamic> json ) {
    final decimalPlaces = json["decimal_places"] as int;
    final coinAcronym = json["coin_acronym"] as String;
    final coinSymbol = json["coin_symbol"] as String;
    final thousandSeparator = json["thousand_separator"] as String;
    final decimalSeparator = json["decimal_separator"] as String;

    String format( Object? value ) {
      return Session.coinFormatter.intToCoin(value as int, leftSymbol: coinSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator, decimalPlaces: decimalPlaces);
    }

    return AccountModel(
      id: json["id"] as String,
      name: json["name"] as String,
      father: json["father"] as String,
      typeAccount: json["type_account"] as String,
      isDefault: json["is_default"] as bool,
      isBlocked: json["is_blocked"] as bool,
      isInvestmentAccount: json["is_investment_account"] as bool,
      amount: format(json["amount"]),
      oldBalance: format(json["old_balance"]),
      // Firestore returns whole numbers as int even when they were saved from a double.
      qtdStock: ( json["qtd_stock"] as num ).toDouble(),
      icon: IconModel.tryFromJson(json),
      coinAcronym: coinAcronym,
      coinSymbol: coinSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      decimalPlaces: decimalPlaces,
      hasRate: json["has_rate"] as bool,
      hasQtdStock: json["has_qtd_stock"] as bool,
      rate: ( json["rate"] as num? )?.toInt() ?? 0,
      // Only crypto accounts have a ticker.
      cryptoTicker: json["crypto_ticker"] as String?,
      // Only the assets created by the import of a brokerage note have a ticker.
      ticker: json["ticker"] as String?,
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
      investmentAmount: entity.investmentAmount,
      childrenAmount: entity.childrenAmount,
      totalAmount: entity.totalAmount,
      hasRate: entity.hasRate,
      rate: entity.rate,
      investmentChildren: entity.investmentChildren,
      accountsChildren: entity.accountsChildren,
      hasQtdStock: entity.hasQtdStock,
      cryptoTicker: entity.cryptoTicker,
      ticker: entity.ticker,
    );
  }

}
