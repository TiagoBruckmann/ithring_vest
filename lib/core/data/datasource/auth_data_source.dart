import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/user_model.dart';
import 'package:ithring_vest/session.dart';

abstract class AuthDataSource {
  Future<UserModel> verifyConnection();
  Future<UserModel> registerUserWithEmail( UserModel user, String password );
  Future<UserModel> loginWithEmail( String email, String password );
  Future<void> forgotPassword( String email );
  Future<void> logout();
}

@Injectable(as: AuthDataSource)
class AuthDataSourceImpl implements AuthDataSource {
  final FirebaseFirestore db;
  final FirebaseAuth auth;
  AuthDataSourceImpl( this.db, this.auth);

  @override
  Future<UserModel> verifyConnection() async {
    try {
      final User? user = auth.currentUser;
      if ( user == null ) {
        throw UnauthorizedException("toast.error.user_unauthorized");
      }

      return await _getUserData(user.uid);
    } on UnauthorizedException {
      rethrow;
    } catch (e, st) {
      Session.crash.onError("verifyConnection_error", error: e, stackTrace: st);
      throw GeneralException("toast.error.general");
    }
  }

  /// Creates the Auth user and its `users/{uid}` document. If the document cannot be written,
  /// the Auth user is removed so the account does not stay half created.
  @override
  Future<UserModel> registerUserWithEmail( UserModel user, String password ) async {
    User? firebaseUser;
    try {
      final firebaseUserCredential = await auth.createUserWithEmailAndPassword(
        email: user.email,
        password: password,
      );

      firebaseUser = firebaseUserCredential.user;
      if ( firebaseUser == null ) {
        Session.crash.onError("registerUserWithEmail_null_user");
        throw ServerExceptions("toast.error.user_register_failed");
      }

      user = user.setRegisterData(firebaseUser.uid);

      await db.collection("users").doc(user.id).set(user.registerUserToJson(user.id));
      await _updateDisplayName(firebaseUser, user.name);

      return user;
    } on FirebaseAuthException catch (e, st) {
      throw _mapAuthException(e, st);
    } on ServerExceptions {
      rethrow;
    } catch (e, st) {
      Session.crash.onError("registerUserWithEmail_error", error: e, stackTrace: st);
      await _rollbackRegister(firebaseUser);
      throw GeneralException("toast.error.user_register_failed");
    }
  }

  @override
  Future<UserModel> loginWithEmail( String email, String password ) async {
    try {
      final firebaseUserCredential = await auth.signInWithEmailAndPassword(email: email, password: password);

      final firebaseUser = firebaseUserCredential.user;
      if ( firebaseUser == null ) {
        Session.crash.onError("loginWithEmail_null_user");
        throw ServerExceptions("toast.error.login_failed");
      }

      return await _getUserData(firebaseUser.uid);

    } on UnauthorizedException {
      rethrow;
    } on ServerExceptions {
      rethrow;
    } on FirebaseAuthException catch (e, st) {
      throw _mapAuthException(e, st);
    } catch (e, st) {
      Session.crash.onError("loginWithEmail_error", error: e, stackTrace: st);
      throw GeneralException("toast.error.login_failed");
    }
  }

  @override
  Future<void> forgotPassword( String email ) async {
    try {
      await auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e, st) {
      // Does not reveal whether the e-mail is registered.
      if ( e.code == "user-not-found" ) {
        return;
      }

      throw _mapAuthException(e, st);
    } catch (e, st) {
      Session.crash.onError("forgotPassword_error", error: e, stackTrace: st);
      throw GeneralException("toast.error.general");
    }
  }

  @override
  Future<void> logout() async {
    try {
      await auth.signOut();
    } catch (e, st) {
      Session.crash.onError("logout_error", error: e, stackTrace: st);
      throw GeneralException("toast.error.general");
    }
  }

  Future<UserModel> _getUserData( String userId ) async {
    final response = await db.collection("users").doc(userId).get();
    final data = response.data();
    if ( !response.exists || data == null ) {
      Session.crash.onError("userDocumentNotFound");
      throw UnauthorizedException("toast.error.user_unauthorized");
    }

    return UserModel.fromJson(data);
  }

  /// The display name is cosmetic; failing to set it must not undo the register.
  Future<void> _updateDisplayName( User firebaseUser, String name ) async {
    try {
      await firebaseUser.updateDisplayName(name);
    } catch (e, st) {
      Session.crash.onError("registerUserWithEmail_display_name_error", error: e, stackTrace: st);
    }
  }

  Future<void> _rollbackRegister( User? firebaseUser ) async {
    if ( firebaseUser == null ) {
      return;
    }

    try {
      await firebaseUser.delete();
    } catch (e, st) {
      Session.crash.onError("registerUserWithEmail_rollback_error", error: e, stackTrace: st);
    }
  }

  Exception _mapAuthException( FirebaseAuthException e, StackTrace st ) {
    Session.crash.onError("authException_${e.code}", error: e, stackTrace: st);

    switch (e.code) {
      case "weak-password":
        return WeekPasswordException("validations.invalid.password");
      case "email-already-in-use":
        return EmailUsedException("validations.invalid.email_already_in_use");
      case "invalid-email":
        return InvalidEmailException("validations.invalid.email");
      case "invalid-credential":
      case "user-not-found":
      case "wrong-password":
        return UserNotFoundException("validations.invalid.user");
      default:
        return ServerExceptions("toast.error.server");
    }
  }

}
