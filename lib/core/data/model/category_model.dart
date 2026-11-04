import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/data/model/icon_model.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/session.dart';

class CategoryModel extends CategoryEntity with Equatable {
  CategoryModel(super.id, super.name, super.icon, super.isRevenue, super.isEssentialExpense, super.valueLimit, super.valueSpent, super.percentage, super.decimalPlaces, { super.coinAcronym = "", super.coinSymbol = "", super.thousandSeparator = "", super.decimalSeparator = "" });

  /// Default categories (liquibase) have empty currency fields; empty values make the UI use the
  /// user's currency, and [CategoryEntity.toJson] saves the user's currency in the user copy.
  factory CategoryModel.fromJson( Map<String, dynamic> json ) {
    return CategoryModel(
      json["id"] as String,
      json["name"] as String,
      IconModel.tryFromJson(json),
      json["is_revenue"] as bool,
      json["is_essential_expense"] as bool,
      json["value_limit"] as int,
      json["value_spent"] as int,
      json["percentage"] as int,
      json["decimal_places"] as int,
      coinAcronym: json["coin_acronym"] as String,
      coinSymbol: json["coin_symbol"] as String,
      thousandSeparator: json["thousand_separator"] as String,
      decimalSeparator: json["decimal_separator"] as String,
    );
  }

  factory CategoryModel.fromEntity( CategoryEntity entity ) {
    String id = entity.id;
    if ( id.trim().isEmpty ) {
      id = Session.utils.getRandomString(20);
    }

    return CategoryModel(
      id,
      entity.name,
      entity.icon,
      entity.isRevenue,
      entity.isEssentialExpense,
      entity.valueLimit,
      entity.valueSpent,
      entity.percentage,
      entity.decimalPlaces,
      coinAcronym: entity.coinAcronym,
      coinSymbol: entity.coinSymbol,
      thousandSeparator: entity.thousandSeparator,
      decimalSeparator: entity.decimalSeparator,
    );
  }

}
