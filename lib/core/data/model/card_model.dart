import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/session.dart';

class CardModel extends CardEntity with Equatable {
  CardModel({ required super.name, required super.accountId, required super.coinSymbol, required super.thousandSeparator, required super.decimalSeparator, required super.instatementAmount, required super.valueLimit, required super.valueSpent, required super.percentage, required super.closedDate, required super.dueDate,  super.id, super.isActive });

  factory CardModel.fromJson( Map<String, dynamic> json ) {
    return CardModel(
      id: json["id"] as String,
      accountId: json["account_id"] as String,
      name: json["name"] as String,
      valueLimit: Session.coinFormatter.doubleToCoin(json["value_limit"] as double),
      valueSpent: Session.coinFormatter.doubleToCoin(json["value_spent"] as double),
      instatementAmount: Session.coinFormatter.doubleToCoin(json["installment_amount"] as double),
      percentage: Session.coinFormatter.doubleToPercentage(json["percentage"] as double),
      isActive: json["is_active"] as bool,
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
      coinSymbol: entity.coinSymbol,
      thousandSeparator: entity.thousandSeparator,
      decimalSeparator: entity.decimalSeparator,
      closedDate: entity.closedDate,
      dueDate: entity.dueDate,
    );
  }
  
}
