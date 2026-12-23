import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/card_model.dart';
import 'package:ithring_vest/core/domain/usecases/release_balance_calculator.dart';
import 'package:ithring_vest/session.dart';

abstract class CardDataSource {
  Future<List<CardModel>> getCards();
  Future<void> createCard( CardModel card, { Map<String, dynamic>? userStatus } );
  Future<void> updateCard( Map<String, dynamic> card );
  Future<void> deleteCard( String cardId );
}

@Injectable(as: CardDataSource)
class CardDataSourceImpl extends CardDataSource {
  final FirebaseFirestore db;
  final FirebaseUtils utils;
  CardDataSourceImpl( this.db, this.utils );

  static const moduleName = "Card";

  static const String notFoundKey = "toast.error.release_card_not_found";

  CollectionReference<Map<String, dynamic>> _cards( String userId ) => db.collection("cards").doc(userId).collection(userId);

  @override
  Future<List<CardModel>> getCards() async {
    try {
      final userId = utils.validateUser(moduleName);

      final snapshot = await _cards(userId).get();
      return snapshot.docs
        .map((doc) => CardModel.fromJson(doc.data()))
        .toList()
        ..sort((a, b) => _getCardsPriority(a).compareTo(_getCardsPriority(b)));

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("getCards_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("getCards_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// [userStatus], when informed, updates the register step in the same batch.
  @override
  Future<void> createCard( CardModel card, { Map<String, dynamic>? userStatus } ) async {
    try {
      final userId = utils.validateUser(moduleName);

      final WriteBatch batch = db.batch();
      batch.set(_cards(userId).doc(card.id), card.toJson());

      if ( userStatus != null ) {
        batch.update(db.collection("users").doc(userId), userStatus);
      }

      await batch.commit();

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("createCard_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("createCard_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// The percentage is recalculated from the spent value stored at this moment (product rule),
  /// never from the one in memory.
  @override
  Future<void> updateCard( Map<String, dynamic> card ) async {
    try {
      final userId = utils.validateUser(moduleName);
      final ref = _cards(userId).doc(card["id"] as String);

      await db.runTransaction<void>(( transaction ) async {
        final data = ( await transaction.get(ref) ).data();
        if ( data == null ) {
          throw GeneralException(notFoundKey);
        }

        final limit = ( card["value_limit"] ?? data["value_limit"] ) as int;
        transaction.update(ref, {
          ...card,
          "percentage": ReleaseBalanceCalculator.usedPercentage(data["value_spent"] as int, limit),
        });
      });

    } on UnauthorizedException {
      rethrow;
    } on GeneralException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("updateCard_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("updateCard_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  @override
  Future<void> deleteCard( String cardId ) async {
    try {
      final userId = utils.validateUser(moduleName);
      await _cards(userId).doc(cardId).delete();

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("deleteCard_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("deleteCard_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  int _getCardsPriority( CardModel card ) {
    if ( card.isActive ) return 0; // 1º
    return 1; // 2º
  }

}
