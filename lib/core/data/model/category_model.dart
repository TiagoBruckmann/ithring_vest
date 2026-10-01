import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/session.dart';

class CategoryModel extends CategoryEntity with Equatable {
  CategoryModel(super.id, super.name, super.icon, super.isRevenue, super.isEssentialExpense, super.valueLimit, super.valueSpent, super.percentage, { super.coinSymbol = "", super.thousandSeparator = "", super.decimalSeparator = "" });

  factory CategoryModel.fromJson( Map<String, dynamic> json ) {
    return CategoryModel(
      json["id"] as String,
      json["name"] as String,
      Session.utils.buildIconFromApi(json["icon"] as int, json["icon_color"] as int, json["icon_font_family"] as String),
      json["is_revenue"] as bool,
      json["is_essential_expense"] as bool,
      json["value_limit"] as double,
      json["value_spent"] as double,
      json["percentage"] as double,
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
      coinSymbol: entity.coinSymbol,
      thousandSeparator: entity.thousandSeparator,
      decimalSeparator: entity.decimalSeparator,
    );
  }

}
