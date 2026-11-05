import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

void main() {
  group( 'Data exceptions', () {
    test( 'should keep the message informed by the data source', () {
      expect(ServerExceptions("a.server").message, "a.server");
      expect(InvalidResponseExceptions("a.invalid_response").message, "a.invalid_response");
      expect(CacheExceptions("a.cache").message, "a.cache");
      expect(WeekPasswordException("a.week_password").message, "a.week_password");
      expect(EmailUsedException("a.email_used").message, "a.email_used");
      expect(InvalidEmailException("a.invalid_email").message, "a.invalid_email");
      expect(UserPwdNotFoundException("a.user_pwd_not_found").message, "a.user_pwd_not_found");
      expect(UserNotFoundException("a.user_not_found").message, "a.user_not_found");
      expect(UnauthorizedException("a.unauthorized").message, "a.unauthorized");
      expect(GeneralException("a.general").message, "a.general");
    } );

    test( 'should map the exceptions without a dedicated failure to the general failure', () {
      // Exceptions declared but not thrown by any data source today.
      expect(ExceptionMapper.toFailure(InvalidResponseExceptions("a.b")), GeneralFailure(ExceptionMapper.generalErrorKey));
      expect(ExceptionMapper.toFailure(CacheExceptions("a.b")), GeneralFailure(ExceptionMapper.generalErrorKey));
      expect(ExceptionMapper.toFailure(UserPwdNotFoundException("a.b")), GeneralFailure(ExceptionMapper.generalErrorKey));
    } );

    test( 'should fall back to the unauthorized key when the message is not an i18n key', () {
      expect(ExceptionMapper.toFailure(UnauthorizedException("User is not signed in")), UnauthorizedFailure("toast.error.user_unauthorized"));
    } );
  } );
}
