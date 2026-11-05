import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';

void main() {
  group( 'StepMissingEnum', () {
    test( 'should keep the register steps in order (names are persisted in step_missing)', () {
      // Act / Assert
      expect(StepMissingEnum.values.map((value) => value.name), ["categories", "categoriesSelected", "accounts", "creditCard"]);
    } );
  } );
}
