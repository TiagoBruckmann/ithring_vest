import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/user_model.dart';
import 'package:ithring_vest/core/data/repositories/auth_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/data_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockAuthDataSource dataSource;
  late AuthRepoImpl repo;

  final user = UserModel.fromJson(userJson());

  setUpAll( () {
    registerFallbackValue(UserModel.fromEntity(buildUser()));
  } );

  setUp( () {
    dataSource = MockAuthDataSource();
    repo = AuthRepoImpl(dataSource);
  } );

  group( 'AuthRepoImpl.verifyConnection', () {
    test( 'should return the connected user', () async {
      when(() => dataSource.verifyConnection()).thenAnswer((_) async => user);

      final result = await repo.verifyConnection();

      expect(result.getRight().toNullable(), user);
    } );

    test( 'should return UnauthorizedFailure when there is no session', () async {
      when(() => dataSource.verifyConnection()).thenThrow(UnauthorizedException("toast.error.user_unauthorized"));

      final result = await repo.verifyConnection();

      expect(result.getLeft().toNullable(), UnauthorizedFailure("toast.error.user_unauthorized"));
    } );
  } );

  group( 'AuthRepoImpl.registerUserWithEmail', () {
    test( 'should send the user without id and return the registered user', () async {
      // Arrange
      when(() => dataSource.registerUserWithEmail(any(), any())).thenAnswer((_) async => user);

      // Act
      final result = await repo.registerUserWithEmail(buildUser(id: "ignored"), "secret123");

      // Assert
      expect(result.getRight().toNullable(), user);
      final sent = verify(() => dataSource.registerUserWithEmail(captureAny(), "secret123")).captured.single as UserModel;
      expect(sent.id, "");
      expect(sent.coinAcronym, "BRL");
    } );
  } );

  group( 'AuthRepoImpl.loginWithEmail', () {
    test( 'should return the logged user', () async {
      when(() => dataSource.loginWithEmail(any(), any())).thenAnswer((_) async => user);

      final result = await repo.loginWithEmail("murtagh@example.com", "secret123");

      expect(result.getRight().toNullable(), user);
    } );
  } );

  group( 'AuthRepoImpl.forgotPassword', () {
    test( 'should return InvalidEmailFailure when the e-mail is invalid', () async {
      when(() => dataSource.forgotPassword(any())).thenThrow(InvalidEmailException("validations.invalid.email"));

      final result = await repo.forgotPassword("invalid");

      expect(result.getLeft().toNullable(), InvalidEmailFailure("validations.invalid.email"));
    } );
  } );

  group( 'AuthRepoImpl.logout', () {
    test( 'should return GeneralFailure when the sign out fails', () async {
      when(() => dataSource.logout()).thenThrow(GeneralException("toast.error.general"));

      final result = await repo.logout();

      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );
  } );

  group( 'AuthRepoImpl.deleteAccount', () {
    test( 'should delete the account with the password', () async {
      // Arrange
      when(() => dataSource.deleteAccount(any())).thenAnswer((_) async {});

      // Act
      final result = await repo.deleteAccount("secret123");

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => dataSource.deleteAccount("secret123")).called(1);
    } );

    test( 'should return the wrong password failure', () async {
      // Arrange
      when(() => dataSource.deleteAccount(any())).thenThrow(UserPwdNotFoundException("validations.invalid.current_password"));

      // Act
      final result = await repo.deleteAccount("wrong");

      // Assert
      expect(result.getLeft().toNullable(), UserPwdNotFoundFailure("validations.invalid.current_password"));
    } );
  } );
}
