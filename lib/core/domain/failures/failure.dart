import 'package:equatable/equatable.dart';

abstract class Failure {
  final String message;
  const Failure(this.message);
}

class ServerFailure extends Failure with Equatable {
  final String errorMessage;
  ServerFailure( this.errorMessage ) : super(errorMessage);

  @override
  List<Object?> get props => [errorMessage];

}

class InvalidResponseFailure extends Failure with Equatable {
  final String errorMessage;
  InvalidResponseFailure( this.errorMessage ) : super(errorMessage);

  @override
  List<Object?> get props => [errorMessage];

}

class WeekPasswordFailure extends Failure with Equatable {
  final String errorMessage;
  WeekPasswordFailure( this.errorMessage ) : super(errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}

class UsedEmailFailure extends Failure with Equatable {
  final String errorMessage;
  UsedEmailFailure( this.errorMessage ) : super(errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}

class InvalidEmailFailure extends Failure with Equatable {
  final String errorMessage;
  InvalidEmailFailure( this.errorMessage ) : super(errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}

class UserPwdNotFoundFailure extends Failure with Equatable {
  final String errorMessage;
  UserPwdNotFoundFailure( this.errorMessage ) : super(errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}

class UserNotFoundFailure extends Failure with Equatable {
  final String errorMessage;
  UserNotFoundFailure( this.errorMessage ) : super(errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}

class UnauthorizedFailure extends Failure with Equatable {
  final String errorMessage;
  UnauthorizedFailure( this.errorMessage ) : super(errorMessage);

  @override
  List<Object?> get props => [errorMessage];

}

class GeneralFailure extends Failure with Equatable {
  final String errorMessage;
  GeneralFailure( this.errorMessage ) : super(errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}

/// A business rule from docs/product-context.md blocked the operation (message is an i18n key).
class BusinessRuleFailure extends Failure with Equatable {
  final String errorMessage;
  BusinessRuleFailure( this.errorMessage ) : super(errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}
