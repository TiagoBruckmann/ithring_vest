import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/repositories/user_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/data_mocks.dart';

void main() {
  late MockUserDataSource dataSource;
  late UserRepoImpl repo;

  setUp( () {
    dataSource = MockUserDataSource();
    repo = UserRepoImpl(dataSource);
  } );

  group( 'UserRepoImpl.updateUser', () {
    test( 'should pass the fields to the data source and return Right', () async {
      // Arrange
      when(() => dataSource.updateUser(any())).thenAnswer((_) async {});

      // Act
      final result = await repo.updateUser({"step_missing": "accounts"});

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => dataSource.updateUser({"step_missing": "accounts"})).called(1);
    } );

    test( 'should return UnauthorizedFailure when there is no signed in user', () async {
      when(() => dataSource.updateUser(any())).thenThrow(UnauthorizedException("toast.error.fail_get_user"));

      final result = await repo.updateUser({"step_missing": "accounts"});

      expect(result.getLeft().toNullable(), UnauthorizedFailure("toast.error.fail_get_user"));
    } );
  } );
}
