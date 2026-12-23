import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/auth_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/secure_storage_mock.dart';

void main() {
  late MockAuthRepo repo;
  late MockMonthlySummaryRepo summaryRepo;
  late MockBrokerageNoteRepo brokerageRepo;
  late AuthUseCase useCase;

  setUp( () {
    repo = MockAuthRepo();
    summaryRepo = MockMonthlySummaryRepo();
    brokerageRepo = MockBrokerageNoteRepo();
    useCase = AuthUseCase(repo, summaryRepo, brokerageRepo);
    when(() => summaryRepo.clear()).thenAnswer((_) async => right(null));
    when(() => brokerageRepo.clearTickers()).thenAnswer((_) async {});
    when(() => repo.logout()).thenAnswer((_) async => right(null));
  } );

  group( 'AuthUseCase.loginWithEmail', () {
    test( 'should remember only the e-mail, never the password', () async {
      final storage = mockSecureStorage();
      when(() => repo.loginWithEmail(any(), any())).thenAnswer((_) async => right(buildUser()));

      await useCase.loginWithEmail("murtagh@example.com", "secret", true);

      expect(storage["login_email"], "murtagh@example.com");
      expect(storage.values, isNot(contains("secret")));
    } );

    test( 'should forget the e-mail when remember me is off', () async {
      final storage = mockSecureStorage({"login_email": "old@example.com"});
      when(() => repo.loginWithEmail(any(), any())).thenAnswer((_) async => right(buildUser()));

      await useCase.loginWithEmail("murtagh@example.com", "secret", false);

      expect(storage.containsKey("login_email"), isFalse);
      expect(storage["remember_login"], "false");
    } );
  } );

  group( 'AuthUseCase.verifyConnection', () {
    test( 'should restore the session when remember me is on', () async {
      mockSecureStorage();
      when(() => repo.verifyConnection()).thenAnswer((_) async => right(buildUser()));

      final result = await useCase.verifyConnection();

      expect(result.isRight(), isTrue);
      verifyNever(() => repo.logout());
    } );

    test( 'should sign out and not restore the session when remember me is off', () async {
      mockSecureStorage({"remember_login": "false"});

      final result = await useCase.verifyConnection();

      expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
      verify(() => repo.logout()).called(1);
      verifyNever(() => repo.verifyConnection());
    } );

    test( 'should clear the analysis cache before signing out when remember me is off', () async {
      mockSecureStorage({"remember_login": "false"});

      await useCase.verifyConnection();

      verifyInOrder([
        () => summaryRepo.clear(),
        () => brokerageRepo.clearTickers(),
        () => repo.logout(),
      ]);
    } );

    test( 'should keep the analysis cache when the session is restored', () async {
      mockSecureStorage();
      when(() => repo.verifyConnection()).thenAnswer((_) async => right(buildUser()));

      await useCase.verifyConnection();

      verifyNever(() => summaryRepo.clear());
      verifyNever(() => brokerageRepo.clearTickers());
    } );
  } );

  group( 'AuthUseCase.logout', () {
    test( 'should keep the remembered e-mail only when remember me is on', () async {
      final storage = mockSecureStorage({"remember_login": "false", "login_email": "murtagh@example.com"});

      await useCase.logout();

      expect(storage.containsKey("login_email"), isFalse);
    } );

    test( 'should clear the analysis cache and sign out, keeping the remembered e-mail', () async {
      // Arrange
      final storage = mockSecureStorage({"login_email": "murtagh@example.com"});

      // Act
      final result = await useCase.logout();

      // Assert
      expect(result.isRight(), isTrue);
      expect(storage["login_email"], "murtagh@example.com");
      verifyInOrder([
        () => summaryRepo.clear(),
        () => brokerageRepo.clearTickers(),
        () => repo.logout(),
      ]);
    } );

    test( 'should sign out even when the analysis cache can not be cleared', () async {
      // Arrange
      mockSecureStorage();
      when(() => summaryRepo.clear()).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));

      // Act
      final result = await useCase.logout();

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => repo.logout()).called(1);
    } );
  } );

  group( 'AuthUseCase.deleteAccount', () {
    test( 'should delete the account and clear the analysis cache and the remembered login', () async {
      // Arrange
      final storage = mockSecureStorage({"remember_login": "true", "login_email": "murtagh@example.com"});
      when(() => repo.deleteAccount(any())).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.deleteAccount("secret123");

      // Assert
      expect(result.isRight(), isTrue);
      expect(storage.containsKey("login_email"), isFalse);
      expect(storage.containsKey("remember_login"), isFalse);
      verifyInOrder([
        () => repo.deleteAccount("secret123"),
        () => summaryRepo.clear(),
        () => brokerageRepo.clearTickers(),
      ]);
    } );

    test( 'should keep everything on the device when the deletion fails', () async {
      // Arrange
      final storage = mockSecureStorage({"remember_login": "true", "login_email": "murtagh@example.com"});
      when(() => repo.deleteAccount(any())).thenAnswer((_) async => left(UserPwdNotFoundFailure("validations.invalid.current_password")));

      // Act
      final result = await useCase.deleteAccount("wrong");

      // Assert
      expect(result.getLeft().toNullable(), UserPwdNotFoundFailure("validations.invalid.current_password"));
      expect(storage["login_email"], "murtagh@example.com");
      verifyNever(() => summaryRepo.clear());
    } );
  } );

  group( 'AuthUseCase pass-through', () {
    test( 'should register the user with the informed password', () async {
      // Arrange
      final user = buildUser();
      when(() => repo.registerUserWithEmail(user, "secret")).thenAnswer((_) async => right(user));

      // Act
      final result = await useCase.registerUserWithEmail(user, "secret");

      // Assert
      expect(result.getOrElse((_) => buildUser(id: "other")), user);
    } );

    test( 'should return the register failure', () async {
      // Arrange
      final user = buildUser();
      when(() => repo.registerUserWithEmail(user, "123")).thenAnswer((_) async => left(WeekPasswordFailure("toast.error.week_password")));

      // Act
      final result = await useCase.registerUserWithEmail(user, "123");

      // Assert
      expect(result.getLeft().toNullable(), WeekPasswordFailure("toast.error.week_password"));
    } );

    test( 'should forward the google sign in result', () async {
      // Arrange
      when(() => repo.google()).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));

      // Act
      final result = await useCase.google();

      // Assert
      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );

    test( 'should send the password reset e-mail', () async {
      // Arrange
      when(() => repo.forgotPassword("murtagh@example.com")).thenAnswer((_) async => right(null));

      // Act
      final result = await useCase.forgotPassword("murtagh@example.com");

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => repo.forgotPassword("murtagh@example.com")).called(1);
    } );
  } );
}
