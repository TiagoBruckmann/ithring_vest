import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/local_storage.dart';

import '../../../../helpers/secure_storage_mock.dart';

void main() {
  late Map<String, String> storage;
  late LocalStorage localStorage;

  setUp( () {
    storage = mockSecureStorage();
    localStorage = LocalStorage();
  } );

  group( 'LocalStorage.rememberLogin', () {
    test( 'should default to true when nothing was saved', () async {
      // Act
      final result = await localStorage.getRememberLogin();

      // Assert
      expect( result, isTrue );
    } );

    test( 'should persist and read the remember login flag', () async {
      // Act
      await localStorage.saveRememberLogin( false );
      final result = await localStorage.getRememberLogin();

      // Assert
      expect( storage['remember_login'], 'false' );
      expect( result, isFalse );
    } );

    test( 'should default to true when the stored value is not a bool', () async {
      // Arrange
      storage['remember_login'] = 'not-a-bool';

      // Act
      final result = await localStorage.getRememberLogin();

      // Assert
      expect( result, isTrue );
    } );
  } );

  group( 'LocalStorage.loginEmail', () {
    test( 'should return an empty e-mail when nothing was saved', () async {
      // Act
      final result = await localStorage.getLoginEmail();

      // Assert
      expect( result, '' );
    } );

    test( 'should persist, read and delete only the e-mail', () async {
      // Act
      await localStorage.saveLoginEmail( 'murtagh@example.com' );
      final saved = await localStorage.getLoginEmail();
      await localStorage.deleteLoginEmail();

      // Assert
      expect( saved, 'murtagh@example.com' );
      expect( storage.containsKey( 'login_email' ), isFalse );
    } );
  } );

  group( 'LocalStorage.clearLoginData', () {
    test( 'should remove the remember flag and the e-mail', () async {
      // Arrange
      await localStorage.saveRememberLogin( true );
      await localStorage.saveLoginEmail( 'murtagh@example.com' );

      // Act
      await localStorage.clearLoginData();

      // Assert
      expect( storage, isEmpty );
    } );
  } );
}
