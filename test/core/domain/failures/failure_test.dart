import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

void main() {
  group( 'Failure', () {
    final factories = <String, Failure Function( String )>{
      "ServerFailure": ServerFailure.new,
      "InvalidResponseFailure": InvalidResponseFailure.new,
      "WeekPasswordFailure": WeekPasswordFailure.new,
      "UsedEmailFailure": UsedEmailFailure.new,
      "InvalidEmailFailure": InvalidEmailFailure.new,
      "UserPwdNotFoundFailure": UserPwdNotFoundFailure.new,
      "UserNotFoundFailure": UserNotFoundFailure.new,
      "UnauthorizedFailure": UnauthorizedFailure.new,
      "GeneralFailure": GeneralFailure.new,
      "BusinessRuleFailure": BusinessRuleFailure.new,
    };

    for ( final entry in factories.entries ) {
      test( 'should expose the i18n key as message and compare by value for ${entry.key}', () {
        // Arrange
        final create = entry.value;

        // Act
        final failure = create("toast.error.key");

        // Assert
        expect(failure.message, "toast.error.key");
        expect(failure, create("toast.error.key"));
        expect(failure == create("toast.error.other"), isFalse);
      } );
    }

    test( 'should not be equal to a failure of another type with the same message', () {
      // Act / Assert
      expect(ServerFailure("key") == GeneralFailure("key"), isFalse);
    } );
  } );
}
