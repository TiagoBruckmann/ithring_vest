import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/account_model.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/session.dart';

abstract class AccountDataSource {
  Future<List<AccountModel>> getUserAccounts( bool isBlockedFilter );
  Future<void> createUserAccount( AccountModel model );
  Future<void> updateUserAccount( Map<String, dynamic> json );
}

@Injectable(as: AccountDataSource)
class AccountDataSourceImpl implements AccountDataSource {
  final FirebaseFirestore db;
  final FirebaseAuth auth;
  AccountDataSourceImpl( this.db, this.auth );

  @override
  Future<List<AccountModel>> getUserAccounts( bool isBlockedFilter ) async {
    try {
      final userId = _validateUser();

      final snapshot = await db.collection("accounts")
        .where("user_id", isEqualTo: userId)
        .where("is_blocked", isEqualTo: isBlockedFilter)
        .get();

      final list = snapshot.docs
          .map((doc) => AccountModel.fromJson(doc.data()))
          .toList();

      final List<AccountModel> fatherList = List.from(list);
      fatherList.retainWhere((account) => account.father.trim().isNotEmpty);

      for ( final account in fatherList ) {
        final fatherAccountId = list.indexWhere((element) => element.id.trim() == account.father.trim());

        if ( !fatherAccountId.isNegative ) {
          final fatherAccount = list[fatherAccountId];
          list.removeAt(fatherAccountId);

          if ( account.isInvestmentAccount ) {
            fatherAccount.investmentChildren.add(account);
          } else {
            fatherAccount.accountsChildren.add(account);
          }

          list.insert(fatherAccountId, fatherAccount);
          list.removeWhere((element) => element.id.trim() == account.id.trim());
        }

      }
      fatherList.clear();

      final List<AccountModel> tempList = List.from(list);

      for ( final account in tempList ) {

        double investmentAmount = 0;
        double childrenAmount = 0;

        for ( final item in account.investmentChildren ) {
          investmentAmount += Session.coinFormatter.coinToDouble(item.amount);
        }

        for ( final item in account.accountsChildren ) {
          childrenAmount += Session.coinFormatter.coinToDouble(item.amount);
        }

        final double totalAmount = Session.coinFormatter.coinToDouble(account.amount) + investmentAmount + childrenAmount;

        final accountIndex = list.indexWhere((element) => element.id.trim() == account.id);
        final fatherAccount = list[accountIndex];
        list.removeAt(accountIndex);

        list.insert(accountIndex, fatherAccount.copyModelWith(
          investmentAmount: investmentAmount,
          childrenAmount: childrenAmount,
          totalAmount: totalAmount,
        ));

      }

      return list..sort((a, b) => a.amount.compareTo(b.amount));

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

  @override
  Future<void> createUserAccount( AccountModel model ) async {
    try {
      final userId = _validateUser();

      final WriteBatch batch = db.batch();
      final DocumentReference docRef = db.collection("accounts").doc(model.id);
      batch.set(docRef, model.toJson());
      await batch.commit();

      if ( Session.user.stepMissing.trim() == StepMissingEnum.accounts.name ) {
        await db.collection("users").doc(userId).update(Session.user.updStatusRegisterJson());
      }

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

  @override
  Future<void> updateUserAccount( Map<String, dynamic> json ) async {
    try {
      _validateUser();
      final WriteBatch batch = db.batch();
      final DocumentReference docRef = db.collection("accounts").doc(json["id"] as String);
      batch.update(docRef, json);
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

  String _validateUser() {
    final user = auth.currentUser;
    if ( user == null ) {
      const errorMessage = "User unauthorized to Accounts";
      Session.crash.onError("AccountDataSource _validateUser", error: errorMessage);
      throw UnauthorizedException(errorMessage);
    }

    return user.uid;
  }

}
