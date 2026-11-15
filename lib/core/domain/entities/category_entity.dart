import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/session.dart';

class CategoryEntity extends Equatable {

  final String id, name, coinSymbol, thousandSeparator, decimalSeparator;
  final int valueLimit, valueSpent, percentage, decimalPlaces;
  final IconEntity? icon;
  final bool isEssentialExpense, isRevenue, isSelected, isDefaultCoin;
  final String? coinAcronym;

  const CategoryEntity(
    this.id, this.name, this.icon, this.isRevenue,
    this.isEssentialExpense, this.valueLimit, this.valueSpent,
    this.percentage, this.decimalPlaces,
    {
      this.coinSymbol = "", this.thousandSeparator = "", this.decimalSeparator = "", this.isSelected = false,
      this.isDefaultCoin = true, this.coinAcronym,
    }
  );

  /// New user category: nothing spent yet and the currency copied from [coin]. The id is
  /// generated when it is saved.
  factory CategoryEntity.create({
    required String name,
    required IconEntity? icon,
    required bool isRevenue,
    required bool isEssentialExpense,
    required int valueLimit,
    required CoinEntity coin,
  }) {
    return CategoryEntity(
      "",
      name,
      icon,
      isRevenue,
      isEssentialExpense,
      valueLimit,
      0,
      0,
      coin.decimalPlaces,
      coinAcronym: coin.acronym,
      coinSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
    );
  }

  const CategoryEntity.empty() : id = "", name = "", coinSymbol = "", thousandSeparator = "", decimalSeparator = "", icon = null, isRevenue = false, isEssentialExpense = false, valueLimit = 0, valueSpent = 0, percentage = 0, decimalPlaces = 2, isSelected = false, isDefaultCoin = true, coinAcronym = "BRL";

  CategoryEntity copyWith({
    int? valueLimit,
    bool? isSelected,
    bool? isDefaultCoin,
    CoinEntity? coin,
  }) {
    return CategoryEntity(
      id,
      name,
      icon,
      isRevenue,
      isEssentialExpense,
      valueLimit ?? this.valueLimit,
      valueSpent,
      percentage,
      coin?.decimalPlaces ?? decimalPlaces,
      isSelected: isSelected ?? this.isSelected,
      isDefaultCoin: isDefaultCoin ?? this.isDefaultCoin,
      coinAcronym: coin?.acronym ?? coinAcronym,
      coinSymbol: coin?.symbol ?? coinSymbol,
      thousandSeparator: coin?.thousandSeparator ?? thousandSeparator,
      decimalSeparator: coin?.decimalSeparator ?? decimalSeparator,
    );
  }

  bool get hasOwnCoin => ( coinAcronym ?? "" ).trim().isNotEmpty;

  /// Used percentage of the monthly limit, multiplied by 100 (same scale as
  /// [CoinFormatter.intToPercentage]). Calculated at runtime and persisted as `percentage` on every
  /// write (kept for future use); the value read from the database is never written back.
  int get usedPercentage {
    if ( valueLimit <= 0 ) {
      return 0;
    }

    return ( valueSpent * 10000 ) ~/ valueLimit;
  }

  /// Currency fields to persist. Categories without their own currency (default categories)
  /// are saved with the user's currency.
  Map<String, dynamic> _coinJson() {
    if ( hasOwnCoin ) {
      return {
        "coin_acronym": coinAcronym,
        "coin_symbol": coinSymbol,
        "thousand_separator": thousandSeparator,
        "decimal_separator": decimalSeparator,
        "decimal_places": decimalPlaces,
      };
    }

    return {
      "coin_acronym": Session.user.coinAcronym,
      "coin_symbol": Session.user.coinSymbol,
      "thousand_separator": Session.user.thousandSeparator,
      "decimal_separator": Session.user.decimalSeparator,
      "decimal_places": Session.user.decimalPlaces,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "name": name,
      ..._coinJson(),
      "icon": icon?.codePoint,
      "icon_font_family": icon?.fontFamily,
      "icon_color": icon?.color,
      "value_limit": valueLimit,
      "value_spent": valueSpent,
      // Recalculated on every write (never the stale value read from the database).
      "percentage": usedPercentage,
      "is_essential_expense": isEssentialExpense,
      "is_revenue": isRevenue,
      "created_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> updateJson() {
    return {
      "id": id,
      ..._coinJson(),
      "value_limit": valueLimit,
      "value_spent": valueSpent,
      "percentage": usedPercentage,
      "updated_at": DateTime.now().toUtc().toIso8601String(),
    };
  }

  @override
  String toString() => "CategoryEntity($id, $name, isRevenue: $isRevenue, isEssentialExpense: $isEssentialExpense)";

  @override
  List<Object?> get props => [
    id,
    name,
    coinAcronym,
    coinSymbol,
    thousandSeparator,
    decimalSeparator,
    icon,
    isRevenue,
    isEssentialExpense,
    valueLimit,
    valueSpent,
    percentage,
    decimalPlaces,
    isSelected,
    isDefaultCoin,
  ];

}
