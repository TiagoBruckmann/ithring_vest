import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';
import 'package:ithring_vest/session.dart';

class GoalModel extends GoalEntity {
  const GoalModel({
    required super.id,
    required super.name,
    required super.accountId,
    required super.targetAmount,
    required super.importance,
    required super.coinAcronym,
    required super.coinSymbol,
    required super.thousandSeparator,
    required super.decimalSeparator,
    required super.decimalPlaces,
    super.monthlyContribution,
    super.deadline,
  });

  factory GoalModel.fromJson( Map<String, dynamic> json ) {
    final deadline = json["deadline"] as String?;
    return GoalModel(
      id: json["id"] as String,
      name: json["name"] as String,
      accountId: json["account_id"] as String,
      targetAmount: json["target_amount"] as int,
      monthlyContribution: json["monthly_contribution"] as int,
      importance: GoalImportanceEnum.fromKey(json["importance"] as String),
      deadline: ( deadline == null ) ? null : DateTime.parse(deadline),
      coinAcronym: json["coin_acronym"] as String,
      coinSymbol: json["coin_symbol"] as String,
      thousandSeparator: json["thousand_separator"] as String,
      decimalSeparator: json["decimal_separator"] as String,
      decimalPlaces: json["decimal_places"] as int,
    );
  }

  /// A goal without an id (new) gets a random one.
  factory GoalModel.fromEntity( GoalEntity entity ) {
    final id = entity.id.trim().isEmpty ? Session.utils.getRandomString(20) : entity.id;
    return GoalModel(
      id: id,
      name: entity.name,
      accountId: entity.accountId,
      targetAmount: entity.targetAmount,
      monthlyContribution: entity.monthlyContribution,
      importance: entity.importance,
      deadline: entity.deadline,
      coinAcronym: entity.coinAcronym,
      coinSymbol: entity.coinSymbol,
      thousandSeparator: entity.thousandSeparator,
      decimalSeparator: entity.decimalSeparator,
      decimalPlaces: entity.decimalPlaces,
    );
  }

  /// Full document, written on creation.
  Map<String, dynamic> toJson( { required DateTime now } ) {
    final date = now.toUtc().toIso8601String();
    return {
      "id": id,
      "name": name,
      "account_id": accountId,
      "coin_acronym": coinAcronym,
      "coin_symbol": coinSymbol,
      "thousand_separator": thousandSeparator,
      "decimal_separator": decimalSeparator,
      "decimal_places": decimalPlaces,
      ...updateJson(now: now),
      "created_at": date,
    };
  }

  /// Fields that can change after the creation (the currency and the account are fixed).
  Map<String, dynamic> updateJson( { required DateTime now } ) {
    return {
      "id": id,
      "name": name,
      "target_amount": targetAmount,
      "monthly_contribution": monthlyContribution,
      "importance": importance.key,
      "deadline": deadline?.toUtc().toIso8601String(),
      "updated_at": now.toUtc().toIso8601String(),
    };
  }
}
