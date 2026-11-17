import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/connection/connection_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart';
import 'package:ithring_vest/modules/analysis/app/cubit/analysis_cubit.dart';

import '../../../../../helpers/firebase_platform_mocks.dart';

void main() {
  setUpAll( () async {
    await setupFirebasePlatformMocks();
  } );

  tearDown( () async {
    await getIt.reset();
  } );

  group( 'configureDependencies', () {
    test( 'should register the app dependencies in the global getIt', () async {
      // Act
      await configureDependencies();

      // Assert
      expect( getIt, same( GetIt.I ) );
      expect( getIt.isRegistered<ConnectionMobx>(), isTrue );
      expect( getIt.isRegistered<AccountUseCase>(), isTrue );
      expect( getIt.isRegistered<FirebaseFirestore>(), isTrue );
      expect( getIt.isRegistered<FirebaseAuth>(), isTrue );
      expect( getIt.isRegistered<http.Client>(), isTrue );
      expect( getIt.isRegistered<FlutterSecureStorage>(), isTrue );
      expect( getIt.isRegistered<AnalysisUseCase>(), isTrue );
      expect( getIt.isRegistered<AnalysisCubit>(), isTrue );
    } );

    test( 'should resolve the external Firebase and http dependencies lazily from the ExternalModule', () async {
      // Arrange
      await configureDependencies();

      // Act
      final firestore = getIt<FirebaseFirestore>();
      final auth = getIt<FirebaseAuth>();
      final client = getIt<http.Client>();

      // Assert
      expect( firestore, same( FirebaseFirestore.instance ) );
      expect( auth, same( FirebaseAuth.instance ) );
      expect( client, isA<http.Client>() );
      expect( getIt<http.Client>(), same( client ) );
    } );
  } );
}
