import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';

/// Financial goal of the user (`goals/{uid}/{uid}/{id}`).
///
/// The accumulated value is never stored: it is the value of the linked account (with its
/// children when it is a father), converted to the goal currency at runtime.
class GoalEntity extends Equatable {
  final String id, name, accountId;

  /// Target in minor units (value x 100) of the goal currency.
  final int targetAmount;

  /// Planned monthly contribution in minor units; 0 when there is none.
  final int monthlyContribution;
  final GoalImportanceEnum importance;

  /// Deadline (UTC), optional.
  final DateTime? deadline;
  final String coinAcronym, coinSymbol, thousandSeparator, decimalSeparator;
  final int decimalPlaces;

  const GoalEntity({
    required this.id,
    required this.name,
    required this.accountId,
    required this.targetAmount,
    required this.importance,
    required this.coinAcronym,
    required this.coinSymbol,
    required this.thousandSeparator,
    required this.decimalSeparator,
    required this.decimalPlaces,
    this.monthlyContribution = 0,
    this.deadline,
  });

  bool get hasDeadline => deadline != null;

  bool get hasMonthlyContribution => monthlyContribution > 0;

  GoalEntity copyWith({
    String? id,
    String? name,
    int? targetAmount,
    int? monthlyContribution,
    GoalImportanceEnum? importance,
    DateTime? deadline,
    bool clearDeadline = false,
  }) {
    return GoalEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      accountId: accountId,
      targetAmount: targetAmount ?? this.targetAmount,
      monthlyContribution: monthlyContribution ?? this.monthlyContribution,
      importance: importance ?? this.importance,
      deadline: clearDeadline ? null : ( deadline ?? this.deadline ),
      coinAcronym: coinAcronym,
      coinSymbol: coinSymbol,
      thousandSeparator: thousandSeparator,
      decimalSeparator: decimalSeparator,
      decimalPlaces: decimalPlaces,
    );
  }

  @override
  String toString() => "GoalEntity($id)";

  @override
  List<Object?> get props => [id, name, accountId, targetAmount, monthlyContribution, importance, deadline, coinAcronym, coinSymbol, thousandSeparator, decimalSeparator, decimalPlaces];
}
