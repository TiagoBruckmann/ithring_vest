import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/auth_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/user_model.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/data_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late MocktailFirebaseAuth auth;
  late MocktailUser firebaseUser;
  late MocktailUserCredential credential;

  final newUser = UserModel.fromEntity(buildUser(id: ""));

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () {
    db = FakeFirebaseFirestore();
    auth = MocktailFirebaseAuth();
    firebaseUser = MocktailUser();
    credential = MocktailUserCredential();
    when(() => firebaseUser.uid).thenReturn("uid");
    when(() => credential.user).thenReturn(firebaseUser);
  } );

  void stubCreateUser( { Object? error } ) {
    final stub = when(() => auth.createUserWithEmailAndPassword(email: any(named: "email"), password: any(named: "password")));
    if ( error != null ) {
      stub.thenThrow(error);
      return;
    }

    stub.thenAnswer((_) async => credential);
  }

  void stubSignIn( { Object? error } ) {
    final stub = when(() => auth.signInWithEmailAndPassword(email: any(named: "email"), password: any(named: "password")));
    if ( error != null ) {
      stub.thenThrow(error);
      return;
    }

    stub.thenAnswer((_) async => credential);
  }

  group( 'AuthDataSourceImpl.verifyConnection', () {
    test( 'should return the users/{uid} document of the signed in user', () async {
      // Arrange
      await db.collection("users").doc("uid").set(userJson());
      final dataSource = AuthDataSourceImpl(db, MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));

      // Act
      final result = await dataSource.verifyConnection();

      // Assert
      expect(result.id, "uid");
      expect(result.coinAcronym, "BRL");
    } );

    test( 'should throw UnauthorizedException when there is no signed in user', () async {
      final dataSource = AuthDataSourceImpl(db, MockFirebaseAuth());

      await expectLater(dataSource.verifyConnection(), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw UnauthorizedException when the user document does not exist', () async {
      final dataSource = AuthDataSourceImpl(db, MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));

      await expectLater(
        dataSource.verifyConnection(),
        throwsA(isA<UnauthorizedException>().having((e) => e.message, "message", "toast.error.user_unauthorized")),
      );
    } );

    test( 'should throw GeneralException when the user document is corrupted', () async {
      // Arrange
      await db.collection("users").doc("uid").set({"id": "uid"});
      final dataSource = AuthDataSourceImpl(db, MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));

      // Act / Assert
      await expectLater(
        dataSource.verifyConnection(),
        throwsA(isA<GeneralException>().having((e) => e.message, "message", "toast.error.general")),
      );
    } );
  } );

  group( 'AuthDataSourceImpl.registerUserWithEmail', () {
    test( 'should create the users/{uid} document and set the display name', () async {
      // Arrange
      final mockAuth = MockFirebaseAuth();
      final dataSource = AuthDataSourceImpl(db, mockAuth);

      // Act
      final result = await dataSource.registerUserWithEmail(newUser, "secret123");

      // Assert
      final doc = await db.collection("users").doc(result.id).get();
      expect(result.id, isNotEmpty);
      expect(result.photoUrl, "");
      expect(doc.data()?["email"], "murtagh@example.com");
      expect(doc.data()?["coin_acronym"], "BRL");
      expect(mockAuth.currentUser?.displayName, "Murtagh");
    } );

    test( 'should keep the register when the display name cannot be set', () async {
      // Arrange
      stubCreateUser();
      when(() => firebaseUser.updateDisplayName(any())).thenThrow(StateError("boom"));

      // Act
      final result = await AuthDataSourceImpl(db, auth).registerUserWithEmail(newUser, "secret123");

      // Assert
      expect(result.id, "uid");
      expect(( await db.collection("users").doc("uid").get() ).exists, isTrue);
    } );

    test( 'should throw ServerExceptions when Firebase returns no user', () async {
      // Arrange
      stubCreateUser();
      when(() => credential.user).thenReturn(null);

      // Act / Assert
      await expectLater(
        AuthDataSourceImpl(db, auth).registerUserWithEmail(newUser, "secret123"),
        throwsA(isA<ServerExceptions>().having((e) => e.message, "message", "toast.error.user_register_failed")),
      );
    } );

    final authErrors = <String, Matcher>{
      "weak-password": isA<WeekPasswordException>().having((e) => e.message, "message", "validations.invalid.password"),
      "email-already-in-use": isA<EmailUsedException>().having((e) => e.message, "message", "validations.invalid.email_already_in_use"),
      "invalid-email": isA<InvalidEmailException>().having((e) => e.message, "message", "validations.invalid.email"),
      "invalid-credential": isA<UserNotFoundException>().having((e) => e.message, "message", "validations.invalid.user"),
      "user-not-found": isA<UserNotFoundException>(),
      "wrong-password": isA<UserNotFoundException>(),
      "too-many-requests": isA<ServerExceptions>().having((e) => e.message, "message", "toast.error.server"),
    };

    for ( final entry in authErrors.entries ) {
      test( 'should map the auth error ${entry.key}', () async {
        // Arrange
        stubCreateUser(error: FirebaseAuthException(code: entry.key));

        // Act / Assert
        await expectLater(AuthDataSourceImpl(db, auth).registerUserWithEmail(newUser, "secret123"), throwsA(entry.value));
      } );
    }

    test( 'should remove the Auth user when the user document cannot be written', () async {
      // Arrange
      stubCreateUser();
      when(() => firebaseUser.delete()).thenAnswer((_) async {});

      // Act / Assert
      await expectLater(
        AuthDataSourceImpl(failingFirestore(StateError("boom")), auth).registerUserWithEmail(newUser, "secret123"),
        throwsA(isA<GeneralException>().having((e) => e.message, "message", "toast.error.user_register_failed")),
      );
      verify(() => firebaseUser.delete()).called(1);
    } );

    test( 'should still throw GeneralException when the rollback fails', () async {
      // Arrange
      stubCreateUser();
      when(() => firebaseUser.delete()).thenThrow(StateError("rollback"));

      // Act / Assert
      await expectLater(
        AuthDataSourceImpl(failingFirestore(StateError("boom")), auth).registerUserWithEmail(newUser, "secret123"),
        throwsA(isA<GeneralException>()),
      );
    } );

    test( 'should throw GeneralException without rollback when the Auth user was not created', () async {
      // Arrange
      stubCreateUser(error: StateError("boom"));

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).registerUserWithEmail(newUser, "secret123"), throwsA(isA<GeneralException>()));
      verifyNever(() => firebaseUser.delete());
    } );
  } );

  group( 'AuthDataSourceImpl.loginWithEmail', () {
    test( 'should return the user document after signing in', () async {
      // Arrange
      await db.collection("users").doc("uid").set(userJson());
      final dataSource = AuthDataSourceImpl(db, MockFirebaseAuth(mockUser: MockUser(uid: "uid")));

      // Act
      final result = await dataSource.loginWithEmail("murtagh@example.com", "secret123");

      // Assert
      expect(result.id, "uid");
      expect(result.name, "Murtagh");
    } );

    test( 'should throw UnauthorizedException when the user document does not exist', () async {
      final dataSource = AuthDataSourceImpl(db, MockFirebaseAuth(mockUser: MockUser(uid: "uid")));

      await expectLater(dataSource.loginWithEmail("murtagh@example.com", "secret123"), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firebase returns no user', () async {
      // Arrange
      stubSignIn();
      when(() => credential.user).thenReturn(null);

      // Act / Assert
      await expectLater(
        AuthDataSourceImpl(db, auth).loginWithEmail("murtagh@example.com", "secret123"),
        throwsA(isA<ServerExceptions>().having((e) => e.message, "message", "toast.error.login_failed")),
      );
    } );

    test( 'should map wrong credentials to UserNotFoundException', () async {
      // Arrange
      stubSignIn(error: FirebaseAuthException(code: "wrong-password"));

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).loginWithEmail("murtagh@example.com", "wrong"), throwsA(isA<UserNotFoundException>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      // Arrange
      stubSignIn(error: StateError("boom"));

      // Act / Assert
      await expectLater(
        AuthDataSourceImpl(db, auth).loginWithEmail("murtagh@example.com", "secret123"),
        throwsA(isA<GeneralException>().having((e) => e.message, "message", "toast.error.login_failed")),
      );
    } );
  } );

  group( 'AuthDataSourceImpl.forgotPassword', () {
    void stubReset( { Object? error } ) {
      final stub = when(() => auth.sendPasswordResetEmail(email: any(named: "email")));
      if ( error != null ) {
        stub.thenThrow(error);
        return;
      }

      stub.thenAnswer((_) async {});
    }

    test( 'should send the reset e-mail', () async {
      // Arrange
      stubReset();

      // Act
      await AuthDataSourceImpl(db, auth).forgotPassword("murtagh@example.com");

      // Assert
      verify(() => auth.sendPasswordResetEmail(email: "murtagh@example.com")).called(1);
    } );

    test( 'should not reveal that the e-mail is not registered', () async {
      // Arrange
      stubReset(error: FirebaseAuthException(code: "user-not-found"));

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).forgotPassword("unknown@example.com"), completes);
    } );

    test( 'should map the other auth errors', () async {
      // Arrange
      stubReset(error: FirebaseAuthException(code: "invalid-email"));

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).forgotPassword("invalid"), throwsA(isA<InvalidEmailException>()));
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      // Arrange
      stubReset(error: StateError("boom"));

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).forgotPassword("murtagh@example.com"), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'AuthDataSourceImpl.logout', () {
    test( 'should sign out of Firebase Auth', () async {
      // Arrange
      final mockAuth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid"));

      // Act
      await AuthDataSourceImpl(db, mockAuth).logout();

      // Assert
      expect(mockAuth.currentUser, isNull);
    } );

    test( 'should throw GeneralException when the sign out fails', () async {
      // Arrange
      when(() => auth.signOut()).thenThrow(StateError("boom"));

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).logout(), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'AuthDataSourceImpl.deleteAccount', () {
    setUpAll( () {
      registerFallbackValue(EmailAuthProvider.credential(email: "fallback@example.com", password: "fallback"));
    } );

    void stubSignedIn( { Object? reauthError, Object? deleteError } ) {
      when(() => auth.currentUser).thenReturn(firebaseUser);
      when(() => firebaseUser.email).thenReturn("murtagh@example.com");

      final reauth = when(() => firebaseUser.reauthenticateWithCredential(any()));
      if ( reauthError != null ) {
        reauth.thenThrow(reauthError);
      } else {
        reauth.thenAnswer((_) async => credential);
      }

      final delete = when(() => firebaseUser.delete());
      if ( deleteError != null ) {
        delete.thenThrow(deleteError);
      } else {
        delete.thenAnswer((_) async {});
      }
    }

    test( 'should confirm the password, anonymize the user document and delete the Auth user', () async {
      // Arrange
      await db.collection("users").doc("uid").set(userJson());
      stubSignedIn();

      // Act
      await AuthDataSourceImpl(db, auth).deleteAccount("secret123");

      // Assert
      final credentialUsed = verify(() => firebaseUser.reauthenticateWithCredential(captureAny())).captured.single as AuthCredential;
      expect(credentialUsed.providerId, "password");
      verify(() => firebaseUser.delete()).called(1);

      final data = ( await db.collection("users").doc("uid").get() ).data();
      expect(data?["name"], isEmpty);
      expect(data?["email"], isEmpty);
      expect(data?["photo_url"], isEmpty);
      expect(data?["is_deleted"], isTrue);
      expect(data?["coin_acronym"], "BRL");
    } );

    test( 'should throw UnauthorizedException when there is no signed in user', () async {
      // Arrange
      when(() => auth.currentUser).thenReturn(null);

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).deleteAccount("secret123"), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw UnauthorizedException when the user has no e-mail', () async {
      // Arrange
      when(() => auth.currentUser).thenReturn(firebaseUser);
      when(() => firebaseUser.email).thenReturn(null);

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).deleteAccount("secret123"), throwsA(isA<UnauthorizedException>()));
    } );

    for ( final code in ["wrong-password", "invalid-credential"] ) {
      test( 'should map $code to the wrong password message without touching the data', () async {
        // Arrange
        await db.collection("users").doc("uid").set(userJson());
        stubSignedIn(reauthError: FirebaseAuthException(code: code));

        // Act / Assert
        await expectLater(
          AuthDataSourceImpl(db, auth).deleteAccount("wrong"),
          throwsA(isA<UserPwdNotFoundException>().having((e) => e.message, "message", "validations.invalid.current_password")),
        );
        verifyNever(() => firebaseUser.delete());
        expect(( await db.collection("users").doc("uid").get() ).data()?["name"], "Murtagh");
      } );
    }

    test( 'should map the other auth errors', () async {
      // Arrange
      await db.collection("users").doc("uid").set(userJson());
      stubSignedIn(reauthError: FirebaseAuthException(code: "too-many-requests"));

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).deleteAccount("secret123"), throwsA(isA<ServerExceptions>()));
    } );

    test( 'should throw ServerExceptions when the user document cannot be written, keeping the Auth user', () async {
      // Arrange: the document does not exist, so the update fails.
      stubSignedIn();

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).deleteAccount("secret123"), throwsA(isA<ServerExceptions>()));
      verifyNever(() => firebaseUser.delete());
    } );

    test( 'should throw GeneralException on an unexpected error', () async {
      // Arrange
      await db.collection("users").doc("uid").set(userJson());
      stubSignedIn(deleteError: StateError("boom"));

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).deleteAccount("secret123"), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'AuthDataSourceImpl anonymized user', () {
    test( 'should finish the deletion and never sign in a deleted user', () async {
      // Arrange
      await db.collection("users").doc("uid").set({...userJson(), "is_deleted": true});
      when(() => auth.currentUser).thenReturn(firebaseUser);
      when(() => firebaseUser.delete()).thenAnswer((_) async {});
      when(() => auth.signOut()).thenAnswer((_) async {});
      stubSignIn();

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).loginWithEmail("murtagh@example.com", "secret123"), throwsA(isA<UnauthorizedException>()));
      verify(() => firebaseUser.delete()).called(1);
      verify(() => auth.signOut()).called(1);
    } );

    test( 'should still refuse the user when the deletion and the sign out fail', () async {
      // Arrange
      await db.collection("users").doc("uid").set({...userJson(), "is_deleted": true});
      when(() => auth.currentUser).thenReturn(firebaseUser);
      when(() => firebaseUser.delete()).thenThrow(StateError("boom"));
      when(() => auth.signOut()).thenThrow(StateError("boom"));

      // Act / Assert
      await expectLater(AuthDataSourceImpl(db, auth).verifyConnection(), throwsA(isA<UnauthorizedException>()));
    } );
  } );
}
