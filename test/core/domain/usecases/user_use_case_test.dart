import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockUserRepo repo;
  late UserUseCase useCase;

  setUp( () {
    repo = MockUserRepo();
    useCase = UserUseCase(repo);
  } );

  group( 'UserUseCase.finishRegister', () {
    test( 'should finish the register in Firestore and return the updated user', () async {
      when(() => repo.updateUser(any())).thenAnswer((_) async => right(null));
      final user = buildUser(stepMissing: StepMissingEnum.creditCard.name, isRegisterFinished: false);

      final result = await useCase.finishRegister(user);

      final json = verify(() => repo.updateUser(captureAny())).captured.single as Map<String, dynamic>;
      expect(json["is_register_finished"], isTrue);
      expect(result.getOrElse((_) => user).isRegisterFinished, isTrue);
    } );

    test( 'should return the failure without changing the user', () async {
      when(() => repo.updateUser(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      final result = await useCase.finishRegister(buildUser(isRegisterFinished: false));

      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );
}
