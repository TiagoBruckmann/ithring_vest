import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

void main() {
  group( 'ExceptionMapper.toFailure', () {
    test( 'should map each exception to its failure keeping i18n keys', () {
      expect(ExceptionMapper.toFailure(UnauthorizedException("toast.error.fail_get_user")), UnauthorizedFailure("toast.error.fail_get_user"));
      expect(ExceptionMapper.toFailure(WeekPasswordException("validations.invalid.password")), WeekPasswordFailure("validations.invalid.password"));
      expect(ExceptionMapper.toFailure(EmailUsedException("validations.invalid.email_already_in_use")), UsedEmailFailure("validations.invalid.email_already_in_use"));
      expect(ExceptionMapper.toFailure(InvalidEmailException("validations.invalid.email")), InvalidEmailFailure("validations.invalid.email"));
      expect(ExceptionMapper.toFailure(UserNotFoundException("validations.invalid.user")), UserNotFoundFailure("validations.invalid.user"));
      expect(ExceptionMapper.toFailure(ServerExceptions("toast.error.login_failed")), ServerFailure("toast.error.login_failed"));
      expect(ExceptionMapper.toFailure(GeneralException("toast.error.user_register_failed")), GeneralFailure("toast.error.user_register_failed"));
    } );

    test( 'should never expose raw technical messages to the user', () {
      expect(ExceptionMapper.toFailure(ServerExceptions("PERMISSION_DENIED: Missing or insufficient permissions.")), ServerFailure(ExceptionMapper.serverErrorKey));
      expect(ExceptionMapper.toFailure(GeneralException("type 'Null' is not a subtype of type 'String'")), GeneralFailure(ExceptionMapper.generalErrorKey));
    } );

    test( 'should map unknown errors to the general failure', () {
      expect(ExceptionMapper.toFailure(StateError("boom")), GeneralFailure(ExceptionMapper.generalErrorKey));
    } );
  } );
}
