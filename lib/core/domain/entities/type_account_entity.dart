import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';

class TypeAccountEntity extends Equatable {

  final String id, name;
  final bool isSelected, isInvestmentAccount, hasRate, hasQtdStock;
  final int decimalPlaces;
  final IconEntity? icon;
  final int? rate;

  const TypeAccountEntity({
    required this.id, required this.name, required this.decimalPlaces,
    this.isSelected = false, this.isInvestmentAccount = false,
    this.hasRate = false, this.hasQtdStock = false, this.icon, this.rate,
  });

  const TypeAccountEntity.empty() : id = "", name = "", decimalPlaces = 2, isSelected = false, isInvestmentAccount = false, hasRate = false, hasQtdStock = false, icon = null, rate = null;

  TypeAccountEntity copyWith({
    bool? isSelected,
    bool? isInvestmentAccount,
    int? rate,
  }) {
    return TypeAccountEntity(
      id: id,
      name: name,
      decimalPlaces: decimalPlaces,
      isSelected: isSelected ?? this.isSelected,
      isInvestmentAccount: isInvestmentAccount ?? this.isInvestmentAccount,
      icon: icon,
      hasRate: hasRate,
      hasQtdStock: hasQtdStock,
      rate: rate ?? this.rate,
    );
  }

  @override
  String toString() => "TypeAccountEntity($id, $name)";

  @override
  List<Object?> get props => [
    id,
    name,
    isSelected,
    isInvestmentAccount,
    decimalPlaces,
    hasRate,
    hasQtdStock,
    rate,
  ];

}
