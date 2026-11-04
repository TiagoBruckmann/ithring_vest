import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/card_model.dart';
import 'package:ithring_vest/core/data/model/category_model.dart';
import 'package:ithring_vest/core/data/model/user_model.dart';
import 'package:ithring_vest/core/data/repositories/auth_repo.dart';
import 'package:ithring_vest/core/data/repositories/card_repo.dart';
import 'package:ithring_vest/core/data/repositories/category_repo.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  const card = CardEntity.empty();
  const category = CategoryEntity.empty();

  setUpAll( () {
    registerFallbackValue(CardModel.fromEntity(card));
    registerFallbackValue(<CategoryModel>[]);
    registerFallbackValue(UserModel.fromEntity(buildUser()));
  } );

  group( 'CardRepoImpl', () {
    late MockCardDataSource dataSource;
    late CardRepoImpl repo;

    setUp( () {
      dataSource = MockCardDataSource();
      repo = CardRepoImpl(dataSource);
    } );

    test( 'should return the created card with a generated id', () async {
      when(() => dataSource.createCard(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async {});

      final result = await repo.createCard(card);

      expect(result.getOrElse((_) => card).id, isNotEmpty);
    } );

    test( 'should map UnauthorizedException to UnauthorizedFailure', () async {
      when(() => dataSource.getCards()).thenThrow(UnauthorizedException("toast.error.fail_get_user"));

      final result = await repo.getCards();

      expect(result.getLeft().toNullable(), isA<UnauthorizedFailure>());
    } );

    test( 'should map ServerExceptions on update to ServerFailure', () async {
      when(() => dataSource.updateCard(any())).thenThrow(ServerExceptions("unavailable"));

      final result = await repo.updateCard({"id": "card"});

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );

  group( 'CategoryRepoImpl', () {
    late MockCategoryDataSource dataSource;
    late CategoryRepoImpl repo;

    setUp( () {
      dataSource = MockCategoryDataSource();
      repo = CategoryRepoImpl(dataSource);
    } );

    test( 'should pass the register status to the data source', () async {
      when(() => dataSource.updateUserCategories(any(), userStatus: any(named: "userStatus"))).thenAnswer((_) async {});

      final result = await repo.updateUserCategories([category], userStatus: {"step_missing": "accounts"});

      expect(result.isRight(), isTrue);
      verify(() => dataSource.updateUserCategories(any(), userStatus: {"step_missing": "accounts"})).called(1);
    } );

    test( 'should map GeneralException to GeneralFailure with an i18n key', () async {
      when(() => dataSource.getUserCategories()).thenThrow(GeneralException("type 'Null' is not a subtype"));

      final result = await repo.getUserCategories();

      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );
  } );

  group( 'AuthRepoImpl', () {
    late MockAuthDataSource dataSource;
    late AuthRepoImpl repo;

    setUp( () {
      dataSource = MockAuthDataSource();
      repo = AuthRepoImpl(dataSource);
    } );

    test( 'should map the auth exceptions to their failures', () async {
      when(() => dataSource.loginWithEmail(any(), any())).thenThrow(UserNotFoundException("validations.invalid.user"));
      when(() => dataSource.registerUserWithEmail(any(), any())).thenThrow(EmailUsedException("validations.invalid.email_already_in_use"));

      final login = await repo.loginWithEmail("a@b.com", "secret");
      final register = await repo.registerUserWithEmail(buildUser(), "secret");

      expect(login.getLeft().toNullable(), UserNotFoundFailure("validations.invalid.user"));
      expect(register.getLeft().toNullable(), UsedEmailFailure("validations.invalid.email_already_in_use"));
    } );

    test( 'should report Google Sign-In as not available yet', () async {
      final result = await repo.google();

      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.not_available"));
    } );

    test( 'should succeed on logout and forgot password', () async {
      when(() => dataSource.logout()).thenAnswer((_) async {});
      when(() => dataSource.forgotPassword(any())).thenAnswer((_) async {});

      expect(( await repo.logout() ).isRight(), isTrue);
      expect(( await repo.forgotPassword("a@b.com") ).isRight(), isTrue);
    } );
  } );
}
