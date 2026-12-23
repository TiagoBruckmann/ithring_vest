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

  int _toCents( String value ) => Session.coinFormatter.maskToInt(value, thousandSeparator: thousandSeparator, decimalSeparator: decimalSeparator);

  int get valueLimitInCents => _toCents(valueLimit);

  int get valueSpentInCents => _toCents(valueSpent);

  int get instatementAmountInCents => _toCents(instatementAmount);

  /// Used percentage of the limit, multiplied by 100 (same scale as [CoinFormatter.intToPercentage]).
  int get usedPercentage {
    final limit = valueLimitInCents;
    if ( limit <= 0 ) {
      return 0;
    }

    return ( valueSpentInCents * 10000 ) ~/ limit;
  }

  String getAvailableAmount() {
    final available = valueLimitInCents - valueSpentInCents;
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
      "installment_amount": instatementAmountInCents,
      "value_limit": valueLimitInCents,
      "value_spent": valueSpentInCents,
      "percentage": usedPercentage,
      "closed_date": closedDate,
      "due_date": dueDate,
      "is_active": isActive,
      "created_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Fields of the edition. The spent value is not one of them (it may have changed since the card
  /// was loaded); the percentage is recalculated by the data source from the stored one.
  Map<String, dynamic> updateAmountJson() {
    return {
      "id": id,
      "name": name,
      "account_id": accountId,
      "coin_acronym": coinAcronym,
      "coin_symbol": coinSymbol,
      "thousand_separator": thousandSeparator,
      "decimal_separator": decimalSeparator,
      "decimal_places": decimalPlaces,
      "value_limit": valueLimitInCents,
      "closed_date": closedDate,
      "due_date": dueDate,
      "is_active": isActive,
      "updated_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Blocks the card as a consequence of deactivating its linked account.
  Map<String, dynamic> blockJson() {
    return {
      "id": id,
      "is_active": false,
      "updated_at": DateTime.now().toUtc().toIso8601String(),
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
