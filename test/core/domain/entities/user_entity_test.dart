import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';

import '../../../helpers/fixtures/user_fixtures.dart';

void main() {
  group( 'UserEntity register steps', () {
    final steps = {
      StepMissingEnum.categories.name: StepMissingEnum.categoriesSelected.name,
      StepMissingEnum.categoriesSelected.name: StepMissingEnum.accounts.name,
      StepMissingEnum.accounts.name: StepMissingEnum.creditCard.name,
      StepMissingEnum.creditCard.name: "",
    };

    for ( final entry in steps.entries ) {
      test( 'should go from "${entry.key}" to "${entry.value}"', () {
        final user = buildUser(stepMissing: entry.key, isRegisterFinished: false);

        final json = user.updStatusRegisterJson();
        final advanced = user.advanceRegisterStep();

        expect(json["step_missing"], entry.value);
        expect(json["is_register_finished"], entry.value.isEmpty);
        expect(advanced.stepMissing, entry.value);
        expect(advanced.isRegisterFinished, entry.value.isEmpty);
      } );
    }

    test( 'should finish the register from any step when the credit card is skipped', () {
      final user = buildUser(stepMissing: StepMissingEnum.creditCard.name, isRegisterFinished: false);

      final json = user.finishRegisterJson();

      expect(json["step_missing"], "");
      expect(json["is_register_finished"], isTrue);
    } );

    test( 'should persist dates in UTC', () {
      final json = buildUser().updStatusRegisterJson();

      expect(( json["updated_at"] as String ).endsWith("Z"), isTrue);
    } );
  } );
}
