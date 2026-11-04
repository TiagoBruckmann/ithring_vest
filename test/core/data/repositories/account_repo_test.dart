import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/account_model.dart';
import 'package:ithring_vest/core/data/repositories/account_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockAccountDataSource dataSource;
  late AccountRepoImpl repo;

  setUpAll( () {
    registerFallbackValue(AccountModel.fromEntity(buildAccount()));
  } );

  setUp( () {
    dataSource = MockAccountDataSource();
    repo = AccountRepoImpl(dataSource);
  } );

  group( 'AccountRepoImpl.getUserAccounts', () {
    test( 'should return UnauthorizedFailure when data source throws UnauthorizedException', () async {
      when(() => dataSource.getUserAccounts(any())).thenThrow(UnauthorizedException("toast.error.fail_get_user"));

      final result = await repo.getUserAccounts(false);

      expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    } );

    test( 'should return ServerFailure when data source throws ServerExceptions', () async {
      when(() => dataSource.getUserAccounts(any())).thenThrow(ServerExceptions("unavailable"));

      final result = await repo.getUserAccounts(false);

      expect(result.getLeft().toNullable(), isA<ServerFailure>());
    } );
  } );

  group( 'AccountRepoImpl.createUserAccount', () {
    test( 'should pass the register status to the data source and return the account with an id', () async {
      when(() => dataSource.createUserAccount(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async {});

      final result = await repo.createUserAccount(buildAccount(id: ""), userStatus: {"step_missing": "creditCard"});

      final account = result.getOrElse((_) => throw StateError("expected Right"));
      expect(account.id, isNotEmpty);
      verify(() => dataSource.createUserAccount(any(), userStatus: {"step_missing": "creditCard"})).called(1);
    } );

    test( 'should return GeneralFailure when data source throws GeneralException', () async {
      when(() => dataSource.createUserAccount(any(), userStatus: any(named: "userStatus"))).thenThrow(GeneralException("boom"));

      final result = await repo.createUserAccount(buildAccount());

      expect(result.getLeft().toNullable(), isA<GeneralFailure>());
    } );
  } );
}
