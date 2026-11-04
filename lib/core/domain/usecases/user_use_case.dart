import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/user_repo.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

@injectable
class UserUseCase {
  final UserRepo _repo;
  UserUseCase( this._repo );

  /// Concludes the register without creating a credit card.
  Future<Either<Failure, UserEntity>> finishRegister( UserEntity user ) async {
    final response = await _repo.updateUser(user.finishRegisterJson());
    return response.map((_) => user.copyWith(stepMissing: "", isRegisterFinished: true));
  }

}
