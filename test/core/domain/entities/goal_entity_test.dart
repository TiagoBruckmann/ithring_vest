import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';

void main() {
  final deadline = DateTime.utc(2027, 12, 31);

  GoalEntity build({ int monthlyContribution = 0, DateTime? deadline, String name = "Trip" }) {
    return GoalEntity(
      id: "goal",
      name: name,
      accountId: "account",
      targetAmount: 1000000,
      importance: GoalImportanceEnum.medium,
      coinAcronym: "USD",
      coinSymbol: "\$",
      thousandSeparator: ",",
      decimalSeparator: ".",
      decimalPlaces: 2,
      monthlyContribution: monthlyContribution,
      deadline: deadline,
    );
  }

  group( 'GoalEntity', () {
    test( 'should have a deadline only when it is informed', () {
      // Act / Assert
      expect(build().hasDeadline, isFalse);
      expect(build(deadline: deadline).hasDeadline, isTrue);
    } );

    test( 'should have a monthly contribution only when it is above zero', () {
      // Act / Assert
      expect(build().hasMonthlyContribution, isFalse);
      expect(build(monthlyContribution: -1).hasMonthlyContribution, isFalse);
      expect(build(monthlyContribution: 1).hasMonthlyContribution, isTrue);
    } );

    test( 'should keep every field when copying without changes', () {
      // Arrange
      final goal = build(monthlyContribution: 5000, deadline: deadline);

      // Act / Assert
      expect(goal.copyWith(), goal);
    } );

    test( 'should replace the editable fields and keep the account and the currency', () {
      // Arrange
      final goal = build(deadline: deadline);
      final newDeadline = DateTime.utc(2028, 6, 30);

      // Act
      final copy = goal.copyWith(
        id: "new_id",
        name: "House",
        targetAmount: 2000000,
        monthlyContribution: 10000,
        importance: GoalImportanceEnum.high,
        deadline: newDeadline,
      );

      // Assert
      expect(copy.id, "new_id");
      expect(copy.name, "House");
      expect(copy.targetAmount, 2000000);
      expect(copy.monthlyContribution, 10000);
      expect(copy.importance, GoalImportanceEnum.high);
      expect(copy.deadline, newDeadline);
      expect(copy.accountId, "account");
      expect(copy.coinAcronym, "USD");
      expect(copy.coinSymbol, "\$");
      expect(copy.thousandSeparator, ",");
      expect(copy.decimalSeparator, ".");
      expect(copy.decimalPlaces, 2);
    } );

    test( 'should clear the deadline even when a new one is informed', () {
      // Arrange
      final goal = build(deadline: deadline);

      // Act / Assert
      expect(goal.copyWith(clearDeadline: true).deadline, isNull);
      expect(goal.copyWith(clearDeadline: true, deadline: DateTime.utc(2030)).deadline, isNull);
    } );

    test( 'should compare by every field', () {
      // Act / Assert
      expect(build(), build());
      expect(build(), isNot(build(name: "Other")));
      expect(build(), isNot(build(deadline: deadline)));
      expect(build(), isNot(build(monthlyContribution: 1)));
    } );

    test( 'should describe only the id', () {
      // Act / Assert
      expect(build().toString(), "GoalEntity(goal)");
    } );
  } );
}
