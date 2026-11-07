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

  group( 'AccountRepoImpl.getUserAccounts success', () {
    test( 'should return the flat list of the data source with the blocked filter', () async {
      // Arrange
      final account = AccountModel.fromEntity(buildAccount(id: "checking", amount: 150050));
      when(() => dataSource.getUserAccounts(any())).thenAnswer((_) async => [account]);

      // Act
      final result = await repo.getUserAccounts(true);

      // Assert
      expect(result.getRight().toNullable(), [account]);
      verify(() => dataSource.getUserAccounts(true)).called(1);
    } );
  } );

  group( 'AccountRepoImpl.updateUserAccount', () {
    test( 'should send the account as a model keeping its id and currency', () async {
      // Arrange
      when(() => dataSource.updateUserAccount(any(), childrenToBlock: any(named: "childrenToBlock"), cardsToBlock: any(named: "cardsToBlock"))).thenAnswer((_) async {});

      // Act
      final result = await repo.updateUserAccount(
        buildAccount(id: "checking", amount: 150050),
        childrenToBlock: [{"id": "child", "is_blocked": true}],
        cardsToBlock: [{"id": "visa", "is_active": false}],
      );

      // Assert
      expect(result.isRight(), isTrue);
      final captured = verify(() => dataSource.updateUserAccount(
        captureAny(),
        childrenToBlock: captureAny(named: "childrenToBlock"),
        cardsToBlock: captureAny(named: "cardsToBlock"),
      )).captured;
      final sent = captured.first as AccountModel;
      expect(sent.id, "checking");
      expect(sent.amountInCents, 150050);
      expect(sent.coinAcronym, "BRL");
      expect(captured[1], [{"id": "child", "is_blocked": true}]);
      expect(captured.last, [{"id": "visa", "is_active": false}]);
    } );

    test( 'should return ServerFailure when data source throws ServerExceptions', () async {
      when(() => dataSource.updateUserAccount(any(), childrenToBlock: any(named: "childrenToBlock"), cardsToBlock: any(named: "cardsToBlock"))).thenThrow(ServerExceptions("unavailable"));

      final result = await repo.updateUserAccount(buildAccount());

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );

  group( 'AccountRepoImpl.deleteUserAccount', () {
    test( 'should return Right when the account is deleted', () async {
      when(() => dataSource.deleteUserAccount(any())).thenAnswer((_) async {});

      final result = await repo.deleteUserAccount("checking");

      expect(result.isRight(), isTrue);
      verify(() => dataSource.deleteUserAccount("checking")).called(1);
    } );

    test( 'should return UnauthorizedFailure when data source throws UnauthorizedException', () async {
      when(() => dataSource.deleteUserAccount(any())).thenThrow(UnauthorizedException("toast.error.fail_get_user"));

      final result = await repo.deleteUserAccount("checking");

      expect(result.getLeft().toNullable(), UnauthorizedFailure("toast.error.fail_get_user"));
    } );
  } );
}
