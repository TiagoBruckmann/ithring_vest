import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/session.dart';

class CardModel extends CardEntity with Equatable {
  CardModel({ required super.name, required super.accountId, required super.coinAcronym, required super.coinSymbol, required super.thousandSeparator, required super.decimalSeparator, required super.instatementAmount, required super.valueLimit, required super.valueSpent, required super.percentage, required super.closedDate, required super.dueDate,  super.id, super.isActive });

  factory CardModel.fromJson( Map<String, dynamic> json ) {
    return CardModel(
      id: json["id"] as String,
      accountId: json["account_id"] as String,
      name: json["name"] as String,
      valueLimit: Session.coinFormatter.intToCoin(json["value_limit"] as int),
      valueSpent: Session.coinFormatter.intToCoin(json["value_spent"] as int),
      instatementAmount: Session.coinFormatter.intToCoin(json["installment_amount"] as int),
      percentage: Session.coinFormatter.intToPercentage(json["percentage"] as int),
      isActive: json["is_active"] as bool,
      coinAcronym: json["coin_acronym"] as String,
      coinSymbol: json["coin_symbol"] as String,
      thousandSeparator: json["thousand_separator"] as String,
      decimalSeparator: json["decimal_separator"] as String,
      closedDate: json["closed_date"] as int,
      dueDate: json["due_date"] as int,
    );
  }

  factory CardModel.fromEntity( CardEntity entity ) {
    String id = entity.id;
    if ( id.trim().isEmpty ) {
      id = Session.utils.getRandomString(20);
    }

    return CardModel(
      id: id,
      name: entity.name,
      accountId: entity.accountId,
      instatementAmount: entity.instatementAmount,
      valueLimit: entity.valueLimit,
      valueSpent: entity.valueSpent,
      percentage: entity.percentage,
      isActive: entity.isActive,
      coinAcronym: entity.coinAcronym,
      coinSymbol: entity.coinSymbol,
      thousandSeparator: entity.thousandSeparator,
      decimalSeparator: entity.decimalSeparator,
      closedDate: entity.closedDate,
      dueDate: entity.dueDate,
    );
  }
  
}
