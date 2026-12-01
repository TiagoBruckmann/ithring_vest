import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/release_model.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/usecases/release_balance_calculator.dart';
import 'package:ithring_vest/session.dart';

abstract class ReleaseDataSource {
  Future<void> createRelease( ReleaseModel release );
  Future<List<ReleaseModel>> getLastReleases( int limit );
  Future<List<ReleaseModel>> getMonthReleases({ required String monthKey, required int limit, ReleaseModel? startAfter });
}

@Injectable(as: ReleaseDataSource)
class ReleaseDataSourceImpl implements ReleaseDataSource {
  final FirebaseFirestore db;
  final FirebaseUtils utils;
  final AppClock _clock;
  ReleaseDataSourceImpl( this.db, this.utils, this._clock );

  static const moduleName = "Releases";

  static const String accountNotFoundKey = "toast.error.release_account_not_found";
  static const String cardNotFoundKey = "toast.error.release_card_not_found";
  static const String categoryNotFoundKey = "toast.error.release_category_not_found";
  static const String categoryCoinMismatchKey = "toast.error.release_category_coin_mismatch";

  CollectionReference<Map<String, dynamic>> _releases( String userId, String monthKey ) => db.collection("releases").doc(monthKey).collection(userId);

  CollectionReference<Map<String, dynamic>> _accounts( String userId ) => db.collection("accounts").doc(userId).collection(userId);

  CollectionReference<Map<String, dynamic>> _cards( String userId ) => db.collection("cards").doc(userId).collection(userId);

  CollectionReference<Map<String, dynamic>> _categories( String userId, String monthKey ) => db.collection("categories").doc(monthKey).collection(userId);

  /// Saves the release and applies its effects (accounts, card and monthly category) in a single
  /// transaction. The current values are read inside the transaction, so the `percentage` of the
  /// card and of the category is recalculated from the updated spent value.
  @override
  Future<void> createRelease( ReleaseModel release ) async {
    try {
      final userId = utils.validateUser(moduleName);
      final updatedAt = DateTime.now().toUtc().toIso8601String();

      await db.runTransaction<void>(( transaction ) async {
        final accountDeltas = release.accountDeltas;
        final cardRef = ( release.cardDelta != 0 ) ? _cards(userId).doc(release.cardId) : null;
        final categoryRef = ( release.categoryDelta != 0 ) ? _categories(userId, release.monthKey).doc(release.categoryId) : null;

        // Every read happens before the writes (Firestore transaction rule).
        final accounts = <DocumentReference<Map<String, dynamic>>, DocumentSnapshot<Map<String, dynamic>>>{};
        for ( final accountId in accountDeltas.keys ) {
          final ref = _accounts(userId).doc(accountId);
          accounts[ref] = await transaction.get(ref);
        }

        final card = ( cardRef == null ) ? null : await transaction.get(cardRef);
        final category = ( categoryRef == null ) ? null : await transaction.get(categoryRef);

        // Every document is validated before the first write: nothing is written when one is missing.
        final accountsData = {
          for ( final entry in accounts.entries ) entry.key: _require(entry.value, accountNotFoundKey),
        };
        final cardData = ( card == null ) ? null : _require(card, cardNotFoundKey);
        final categoryData = ( category == null ) ? null : _require(category, categoryNotFoundKey);
        if ( categoryData != null ) {
          _requireCategoryCoin(categoryData, release);
        }

        for ( final entry in accountsData.entries ) {
          transaction.update(entry.key, {
            "amount": ( entry.value["amount"] as int ) + ( accountDeltas[entry.key.id] ?? 0 ),
            "updated_at": updatedAt,
          });
        }

        if ( cardRef != null && cardData != null ) {
          transaction.update(cardRef, _spentJson(cardData, release.cardDelta, updatedAt));
        }

        if ( categoryRef != null && categoryData != null ) {
          transaction.update(categoryRef, _spentJson(categoryData, release.categoryDelta, updatedAt));
        }

        transaction.set(_releases(userId, release.monthKey).doc(release.id), release.toJson());
      });

    } on UnauthorizedException {
      rethrow;
    } on GeneralException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("createRelease_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("createRelease_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// Most recent releases of the current budget month.
  @override
  Future<List<ReleaseModel>> getLastReleases( int limit ) async {
    try {
      final userId = utils.validateUser(moduleName);

      final snapshot = await _releases(userId, ReleaseEntity.monthKeyOf(_clock.now()))
        .orderBy("date", descending: true)
        .limit(limit)
        .get();

      return snapshot.docs
          .map((doc) => ReleaseModel.fromJson(doc.data()))
          .toList();

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("getLastReleases_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("getLastReleases_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// One page of the releases of a budget month ([monthKey], e.g. "2026-11"), most recent first;
  /// [startAfter] is the last release of the previous page.
  ///
  /// The cursor is the snapshot of that release: the SDK adds the document id to it, so releases
  /// with the same date are never skipped or repeated between pages. It costs one extra read per
  /// page, but needs only the automatic single-field index of `date` (a composite index is not
  /// possible, because the collection id is the uid of each user).
  @override
  Future<List<ReleaseModel>> getMonthReleases({ required String monthKey, required int limit, ReleaseModel? startAfter }) async {
    try {
      final userId = utils.validateUser(moduleName);
      final releases = _releases(userId, monthKey);

      Query<Map<String, dynamic>> query = releases.orderBy("date", descending: true);

      if ( startAfter != null ) {
        final cursor = await releases.doc(startAfter.id).get();
        if ( !cursor.exists ) {
          throw GeneralException("toast.error.release_not_found");
        }

        query = query.startAfterDocument(cursor);
      }

      final snapshot = await query.limit(limit).get();

      return snapshot.docs
          .map((doc) => ReleaseModel.fromJson(doc.data()))
          .toList();

    } on UnauthorizedException {
      rethrow;
    } on GeneralException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("getMonthReleases_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("getMonthReleases_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// The document must exist: a release never creates an account, card or category.
  Map<String, dynamic> _require( DocumentSnapshot<Map<String, dynamic>> snapshot, String notFoundKey ) {
    final data = snapshot.data();
    if ( data == null ) {
      throw GeneralException(notFoundKey);
    }

    return data;
  }

  /// The category receives [ReleaseEntity.categoryAmount] in its own currency: a release prepared
  /// for another currency is refused. A category without currency is in the user's currency,
  /// which is not known here (it was resolved by the form).
  void _requireCategoryCoin( Map<String, dynamic> data, ReleaseModel release ) {
    final categoryCoin = ( data["coin_acronym"] as String? ?? "" ).trim();
    if ( categoryCoin.isNotEmpty && categoryCoin != release.categoryCoin?.acronym ) {
      throw GeneralException(categoryCoinMismatchKey);
    }
  }

  /// New spent value of a card or category, with the percentage recalculated (product rule).
  Map<String, dynamic> _spentJson( Map<String, dynamic> data, int delta, String updatedAt ) {
    final spent = ( data["value_spent"] as int ) + delta;
    return {
      "value_spent": spent,
      "percentage": ReleaseBalanceCalculator.usedPercentage(spent, data["value_limit"] as int),
      "updated_at": updatedAt,
    };
  }

}
