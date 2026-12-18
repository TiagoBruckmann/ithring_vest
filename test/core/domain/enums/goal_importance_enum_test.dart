import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/goal_importance_enum.dart';

void main() {
  group( 'GoalImportanceEnum', () {
    test( 'should weigh high = 3, medium = 2 and low = 1', () {
      // Act / Assert
      expect(GoalImportanceEnum.high.weight, 3);
      expect(GoalImportanceEnum.medium.weight, 2);
      expect(GoalImportanceEnum.low.weight, 1);
    } );

    test( 'should read every importance back from its key', () {
      for ( final importance in GoalImportanceEnum.values ) {
        // Act / Assert
        expect(GoalImportanceEnum.fromKey(importance.key), importance);
      }

      expect(GoalImportanceEnum.values.map((importance) => importance.key), ["high", "medium", "low"]);
    } );

    test( 'should throw FormatException when the key is unknown', () {
      // Act / Assert
      expect(() => GoalImportanceEnum.fromKey("urgent"), throwsFormatException);
    } );
  } );
}
