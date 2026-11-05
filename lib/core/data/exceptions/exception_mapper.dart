import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

/// Converts the exceptions thrown by data sources into [Failure]s whose message is always an
/// i18n key, so raw Firebase/Dart messages never reach the user.
class ExceptionMapper {

  static const String generalErrorKey = "toast.error.general";
  static const String serverErrorKey = "toast.error.server";
  static const String loginFailedKey = "toast.error.login_failed";

  static Failure toFailure( Object error ) {
    return switch ( error ) {
      UnauthorizedException(:final message) => UnauthorizedFailure(_keyOr(message, "toast.error.user_unauthorized")),
      WeekPasswordException(:final message) => WeekPasswordFailure(_keyOr(message, generalErrorKey)),
      EmailUsedException(:final message) => UsedEmailFailure(_keyOr(message, generalErrorKey)),
      InvalidEmailException(:final message) => InvalidEmailFailure(_keyOr(message, generalErrorKey)),
      UserNotFoundException(:final message) => UserNotFoundFailure(_keyOr(message, generalErrorKey)),
      UserPwdNotFoundException(:final message) => UserPwdNotFoundFailure(_keyOr(message, loginFailedKey)),
      ServerExceptions(:final message) => ServerFailure(_keyOr(message, serverErrorKey)),
      InvalidResponseExceptions(:final message) => InvalidResponseFailure(_keyOr(message, serverErrorKey)),
      GeneralException(:final message) => GeneralFailure(_keyOr(message, generalErrorKey)),
      _ => GeneralFailure(generalErrorKey),
    };
  }

  /// Keeps [message] only when it is an i18n key (e.g. "toast.error.login_failed").
  static String _keyOr( String message, String fallback ) {
    final isKey = RegExp(r'^[a-z0-9_]+(\.[a-z0-9_]+)+$').hasMatch(message.trim());
    return isKey ? message.trim() : fallback;
  }

}
