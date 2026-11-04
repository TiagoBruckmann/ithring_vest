import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/session.dart';

class CardEntity extends Equatable {

  final String id, name, accountId, coinAcronym, coinSymbol, thousandSeparator, decimalSeparator;
  final String instatementAmount, valueLimit, valueSpent, percentage;
  final int closedDate, dueDate, decimalPlaces;
  final bool isActive;

  const CardEntity({
    required this.name, required this.accountId, required this.coinAcronym,
    required this.coinSymbol, required this.thousandSeparator,
    required this.decimalSeparator, required this.instatementAmount,
    required this.valueLimit, required this.valueSpent, required this.percentage,
    required this.closedDate, required this.dueDate, this.id = "", this.isActive = true,
    required this.decimalPlaces,
  });

  const CardEntity.empty() : id = "", name = "", accountId = "", coinAcronym = "", coinSymbol = "", thousandSeparator = "", decimalSeparator = "", instatementAmount = "", valueLimit = "", valueSpent = "", percentage = "", closedDate = 3, dueDate = 10, isActive = true, decimalPlaces = 2;

  factory CardEntity.create( String name, String accountId, String valueLimit, int closedDate, int dueDate, CoinEntity coin ) {
    return CardEntity(
      name: name,
      accountId: accountId,
      coinAcronym: coin.acronym,
      coinSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
      instatementAmount: Session.coinFormatter.intToCoin(0, leftSymbol: coin.symbol, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator, decimalPlaces: coin.decimalPlaces),
      valueLimit: valueLimit,
      valueSpent: Session.coinFormatter.intToCoin(0, leftSymbol: coin.symbol, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator, decimalPlaces: coin.decimalPlaces),
      percentage: Session.coinFormatter.intToPercentage(0),
      closedDate: closedDate,
      dueDate: dueDate,
      decimalPlaces: coin.decimalPlaces,
    );
  }

  String getAvailableAmount() {
    final limit = Session.coinFormatter.maskToInt(valueLimit);
    final spent = Session.coinFormatter.maskToInt(valueSpent);
    final available = limit - spent;

    return Session.coinFormatter.intToCoin(available, leftSymbol: coinSymbol, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator, decimalPlaces: decimalPlaces);
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "user_id": Session.user.id,
      "account_id": accountId,
      "name": name,
      "coin_acronym": coinAcronym,
      "coin_symbol": coinSymbol,
      "thousand_separator": thousandSeparator,
      "decimal_separator": decimalSeparator,
      "decimal_places": decimalPlaces,
      "installment_amount": Session.coinFormatter.maskToInt(instatementAmount),
      "value_limit": Session.coinFormatter.maskToInt(valueLimit),
      "value_spent": Session.coinFormatter.maskToInt(valueSpent),
      "percentage": Session.coinFormatter.maskToInt(percentage),
      "closed_date": closedDate,
      "due_date": dueDate,
      "is_active": isActive,
      "created_at": DateTime.now().toIso8601String(),
    };
  }

  Map<String, dynamic> updateAmountJson() {
    final limit = Session.coinFormatter.maskToInt(valueLimit);
    final installment = Session.coinFormatter.maskToInt(instatementAmount);
    final spent = Session.coinFormatter.maskToInt(valueSpent);

    return {
      "id": id,
      "installment_amount": installment,
      "value_limit": limit,
      "value_spent": spent,
      "percentage": Session.coinFormatter.maskToInt(percentage),
      "closed_date": closedDate,
      "due_date": dueDate,
      "is_active": isActive,
      "updated_at": DateTime.now().toIso8601String(),
    };
  }

  @override
  String toString() => "CardEntity($id, $name)";

  @override
  List<Object?> get props => [
    id, name, accountId, coinAcronym, coinSymbol, thousandSeparator, decimalSeparator,
    instatementAmount, valueLimit, valueSpent, percentage, closedDate, dueDate, isActive, decimalPlaces,
  ];

}
