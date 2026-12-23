import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/account_model.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/session.dart';

abstract class AccountDataSource {
  Future<List<AccountModel>> getUserAccounts( bool isBlockedFilter );
  Future<void> createUserAccount( AccountModel model, { Map<String, dynamic>? userStatus } );
  Future<void> updateUserAccount( AccountModel model, { AccountEntity? original, List<Map<String, dynamic>> childrenToBlock = const [], List<Map<String, dynamic>> cardsToBlock = const [] } );
  Future<void> deleteUserAccount( String accountId );
}

@Injectable(as: AccountDataSource)
class AccountDataSourceImpl implements AccountDataSource {
  final FirebaseFirestore db;
  final FirebaseUtils utils;
  AccountDataSourceImpl( this.db, this.utils );

  static const moduleName = "Accounts";

  CollectionReference<Map<String, dynamic>> _accounts( String userId ) => db.collection("accounts").doc(userId).collection(userId);

  /// Returns the flat list; the hierarchy and aggregators are built in the domain.
  @override
  Future<List<AccountModel>> getUserAccounts( bool isBlockedFilter ) async {
    try {
      final userId = utils.validateUser(moduleName);

      final snapshot = await _accounts(userId)
        .where("is_blocked", isEqualTo: isBlockedFilter)
        .get();

      return snapshot.docs
          .map((doc) => AccountModel.fromJson(doc.data()))
          .toList();

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("getUserAccounts_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("getUserAccounts_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// [userStatus], when informed, updates the register step in the same batch.
  @override
  Future<void> createUserAccount( AccountModel model, { Map<String, dynamic>? userStatus } ) async {
    try {
      final userId = utils.validateUser(moduleName);

      final WriteBatch batch = db.batch();
      batch.set(_accounts(userId).doc(model.id), model.toJson());

      if ( userStatus != null ) {
        batch.update(db.collection("users").doc(userId), userStatus);
      }

      await batch.commit();

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("createUserAccount_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("createUserAccount_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// Only what changed since [original] is written (everything when it is not informed).
  /// [childrenToBlock] (children of an account being deactivated) and [cardsToBlock] (cards linked
  /// to the deactivated accounts) are updated in the same batch.
  @override
  Future<void> updateUserAccount( AccountModel model, { AccountEntity? original, List<Map<String, dynamic>> childrenToBlock = const [], List<Map<String, dynamic>> cardsToBlock = const [] } ) async {
    try {
      final userId = utils.validateUser(moduleName);

      final WriteBatch batch = db.batch();
      batch.update(_accounts(userId).doc(model.id), model.updateJson(original: original));

      for ( final child in childrenToBlock ) {
        batch.update(_accounts(userId).doc(child["id"] as String), child);
      }

      for ( final card in cardsToBlock ) {
        batch.update(db.collection("cards").doc(userId).collection(userId).doc(card["id"] as String), card);
      }

      await batch.commit();

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("updateUserAccount_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("updateUserAccount_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  @override
  Future<void> deleteUserAccount( String accountId ) async {
    try {
      final userId = utils.validateUser(moduleName);
      await _accounts(userId).doc(accountId).delete();

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("deleteUserAccount_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("deleteUserAccount_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

}
