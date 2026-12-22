import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:ithring_vest/core/domain/source/local/injection/module/external_module.dart';

import '../../../../../../helpers/firebase_platform_mocks.dart';

class _TestExternalModule extends ExternalModule {}

void main() {
  late ExternalModule module;

  setUpAll( () async {
    await setupFirebasePlatformMocks();
  } );

  setUp( () {
    module = _TestExternalModule();
  } );

  group( 'ExternalModule', () {
    test( 'should provide the default FirebaseFirestore instance', () {
      // Assert
      expect( module.firestore, same( FirebaseFirestore.instance ) );
    } );

    test( 'should provide the default FirebaseAuth instance', () {
      // Assert
      expect( module.firebaseAuth, same( FirebaseAuth.instance ) );
    } );

    test( 'should provide a new http client', () {
      // Act
      final client = module.httpClient;
      addTearDown( client.close );

      // Assert
      expect( client, isA<http.Client>() );
    } );

    test( 'should provide the encrypted storage used by the local caches', () {
      // Assert
      expect( module.secureStorage, isA<FlutterSecureStorage>() );
    } );

    test( 'should provide the asset bundle of the app (release notes)', () {
      // Assert
      expect( module.assetBundle, same( rootBundle ) );
    } );
  } );
}
