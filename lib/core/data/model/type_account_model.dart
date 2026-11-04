import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/session.dart';

class TypeAccountModel extends TypeAccountEntity with Equatable {
  TypeAccountModel({ required super.id, required super.name, required super.decimalPlaces, super.icon, super.rate, super.isInvestmentAccount });

  factory TypeAccountModel.fromJson( Map<String, dynamic> json ) {

    double? rate;
    if ( json.containsKey("rate") ) {
      rate = json["rate"] as double?;
    }

    Icon? icon;
    if ( json.containsKey("icon") ) {
      icon = Session.utils.buildIconFromApi(json["icon"] as int, json["icon_color"] as int, json["icon_font_family"] as String);
    }

    return TypeAccountModel(
      id: json["id"] as String,
      name: json["name"] as String,
      icon: icon,
      rate: rate,
      isInvestmentAccount: json["is_investment_account"] as bool? ?? false,
      decimalPlaces: json["decimal_places"] as int,
    );
  }

}
