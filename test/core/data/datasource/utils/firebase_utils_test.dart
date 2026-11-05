import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';

import '../../../../helpers/firebase_platform_mocks.dart';

void main() {
  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  group( 'FirebaseUtilsImpl.validateUser', () {
    test( 'should return the uid when there is a signed in user', () {
      // Arrange
      final utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));

      // Act
      final result = utils.validateUser("Accounts");

      // Assert
      expect(result, "uid");
    } );

    test( 'should throw UnauthorizedException when there is no signed in user', () {
      // Arrange
      final utils = FirebaseUtilsImpl(MockFirebaseAuth());

      // Act / Assert
      expect(
        () => utils.validateUser("Accounts"),
        throwsA(isA<UnauthorizedException>().having((e) => e.message, "message", "toast.error.fail_get_user")),
      );
    } );
  } );
}
