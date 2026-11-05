import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/type_account_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/domain_mocks.dart';
import '../../../helpers/fixtures/domain_fixtures.dart';

void main() {
  late MockTypeAccountRepo repo;
  late TypeAccountUseCase useCase;

  setUp( () {
    repo = MockTypeAccountRepo();
    useCase = TypeAccountUseCase(repo);
  } );

  group( 'TypeAccountUseCase', () {
    test( 'should return the type accounts offered in the register', () async {
      // Arrange
      when(() => repo.getUserRegisterTypeAccounts()).thenAnswer((_) async => right([buildTypeAccount()]));

      // Act
      final result = await useCase.getUserRegisterTypeAccounts();

      // Assert
      expect(result.getOrElse((_) => []), [buildTypeAccount()]);
      verifyNever(() => repo.getAllTypeAccounts());
    } );

    test( 'should return every type account', () async {
      // Arrange
      when(() => repo.getAllTypeAccounts()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.getAllTypeAccounts();

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
      verifyNever(() => repo.getUserRegisterTypeAccounts());
    } );
  } );
}
