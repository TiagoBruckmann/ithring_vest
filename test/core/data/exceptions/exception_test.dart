import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

void main() {
  group( 'Data exceptions', () {
    test( 'should keep the message informed by the data source', () {
      expect(ServerExceptions("a.server").message, "a.server");
      expect(InvalidResponseExceptions("a.invalid_response").message, "a.invalid_response");
      expect(WeekPasswordException("a.week_password").message, "a.week_password");
      expect(EmailUsedException("a.email_used").message, "a.email_used");
      expect(InvalidEmailException("a.invalid_email").message, "a.invalid_email");
      expect(UserPwdNotFoundException("a.user_pwd_not_found").message, "a.user_pwd_not_found");
      expect(UserNotFoundException("a.user_not_found").message, "a.user_not_found");
      expect(UnauthorizedException("a.unauthorized").message, "a.unauthorized");
      expect(GeneralException("a.general").message, "a.general");
    } );

    test( 'should map the invalid response and user/password exceptions to their failures', () {
      expect(ExceptionMapper.toFailure(InvalidResponseExceptions("quote.invalid_response")), InvalidResponseFailure("quote.invalid_response"));
      expect(ExceptionMapper.toFailure(InvalidResponseExceptions("Unexpected JSON")), InvalidResponseFailure(ExceptionMapper.serverErrorKey));
      expect(ExceptionMapper.toFailure(UserPwdNotFoundException("toast.error.login_failed")), UserPwdNotFoundFailure("toast.error.login_failed"));
      expect(ExceptionMapper.toFailure(UserPwdNotFoundException("wrong password")), UserPwdNotFoundFailure(ExceptionMapper.loginFailedKey));
    } );

    test( 'should map an unknown error to the general failure', () {
      expect(ExceptionMapper.toFailure(StateError("boom")), GeneralFailure(ExceptionMapper.generalErrorKey));
    } );

    test( 'should fall back to the unauthorized key when the message is not an i18n key', () {
      expect(ExceptionMapper.toFailure(UnauthorizedException("User is not signed in")), UnauthorizedFailure("toast.error.user_unauthorized"));
    } );
  } );
}
