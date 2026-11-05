import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/type_account_model.dart';
import 'package:ithring_vest/core/data/repositories/type_account_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/fixtures/data_fixtures.dart';

void main() {
  late MockTypeAccountDataSource dataSource;
  late TypeAccountRepoImpl repo;

  final checking = TypeAccountModel.fromJson(typeAccountJson(id: "checking", showInUserRegister: true));
  final bitcoin = TypeAccountModel.fromJson(typeAccountJson(id: "bitcoin", showInUserRegister: false));

  setUp( () {
    dataSource = MockTypeAccountDataSource();
    repo = TypeAccountRepoImpl(dataSource);
  } );

  group( 'TypeAccountRepoImpl.getUserRegisterTypeAccounts', () {
    test( 'should return the register types of the data source', () async {
      when(() => dataSource.getUserRegisterTypeAccounts()).thenAnswer((_) async => [checking]);

      final result = await repo.getUserRegisterTypeAccounts();

      expect(result.getRight().toNullable(), [checking]);
    } );

    test( 'should return ServerFailure when the data source fails', () async {
      when(() => dataSource.getUserRegisterTypeAccounts()).thenThrow(ServerExceptions("unavailable"));

      final result = await repo.getUserRegisterTypeAccounts();

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );

  group( 'TypeAccountRepoImpl.getAllTypeAccounts', () {
    test( 'should return all the types of the data source', () async {
      when(() => dataSource.getAllTypeAccounts()).thenAnswer((_) async => [bitcoin]);

      final result = await repo.getAllTypeAccounts();

      expect(result.getRight().toNullable(), [bitcoin]);
    } );

    test( 'should return GeneralFailure when the data source fails', () async {
      when(() => dataSource.getAllTypeAccounts()).thenThrow(GeneralException("type 'Null' is not a subtype"));

      final result = await repo.getAllTypeAccounts();

      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );
  } );
}
