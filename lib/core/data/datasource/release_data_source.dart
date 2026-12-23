import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/invoice_model.dart';
import 'package:ithring_vest/core/data/model/release_model.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/usecases/investment_calculator.dart';
import 'package:ithring_vest/core/domain/usecases/invoice_calculator.dart';
import 'package:ithring_vest/core/domain/usecases/release_balance_calculator.dart';
import 'package:ithring_vest/core/domain/usecases/release_effects.dart';
import 'package:ithring_vest/session.dart';

/// Invoice read inside a transaction; [isNew] when its document does not exist yet.
typedef _InvoiceRead = ({ DocumentReference<Map<String, dynamic>> ref, InvoiceModel invoice, bool isNew });

abstract class ReleaseDataSource {
  Future<void> createRelease( ReleaseModel release );
  Future<void> updateRelease( ReleaseModel previous, ReleaseModel release );
  Future<void> deleteRelease( ReleaseModel release );
  Future<List<ReleaseModel>> getLastReleases( int limit );
  Future<List<ReleaseModel>> getMonthReleases({ required String monthKey, required int limit, ReleaseModel? startAfter });
  Future<List<ReleaseModel>> getMonthInvestments( String monthKey );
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
  static const String assetNotFoundKey = "toast.error.release_asset_not_found";
  static const String assetCoinMismatchKey = "toast.error.release_asset_coin_mismatch";
  static const String assetPositionKey = "toast.error.release_asset_position";
  static const String changedKey = "toast.error.release_changed";
  static const String notEditableKey = "toast.error.release_not_editable";
  static const String inactiveKey = "toast.error.release_inactive";
  static const String invoiceClosedKey = "toast.error.release_invoice_closed";
  static const String invoiceUnavailableKey = "toast.error.release_invoice_unavailable";
  static const String invalidAccountsKey = "toast.error.release_investment_accounts";

  CollectionReference<Map<String, dynamic>> _releases( String userId, String monthKey ) => db.collection("releases").doc(monthKey).collection(userId);

  CollectionReference<Map<String, dynamic>> _accounts( String userId ) => db.collection("accounts").doc(userId).collection(userId);

  CollectionReference<Map<String, dynamic>> _cards( String userId ) => db.collection("cards").doc(userId).collection(userId);

  CollectionReference<Map<String, dynamic>> _invoices( String userId ) => db.collection("invoices").doc(userId).collection(userId);

  CollectionReference<Map<String, dynamic>> _categories( String userId, String monthKey ) => db.collection("categories").doc(monthKey).collection(userId);

  /// Saves the release and applies its effects (accounts, card, monthly category and the asset of
  /// an investment) in a single transaction. The current values are read inside the transaction,
  /// so the `percentage` of the card and of the category is recalculated from the updated spent
  /// value, and the position of the asset is calculated from its current invested value and
  /// quantity. An expense paid with credit is added to the open invoice of the card.
  @override
  Future<void> createRelease( ReleaseModel release ) async {
    try {
      final userId = utils.validateUser(moduleName);
      final updatedAt = DateTime.now().toUtc().toIso8601String();

      await db.runTransaction<void>(( transaction ) async {
        final accountDeltas = release.accountDeltas;
        final cardRef = ( release.cardDelta != 0 ) ? _cards(userId).doc(release.cardId) : null;
        final categoryRef = ( release.categoryDelta != 0 ) ? _categories(userId, release.monthKey).doc(release.categoryId) : null;
        final assetRef = ( release.type.isInvestment ) ? _accounts(userId).doc(release.assetAccountId) : null;

        // Every read happens before the writes (Firestore transaction rule).
        final accounts = <DocumentReference<Map<String, dynamic>>, DocumentSnapshot<Map<String, dynamic>>>{};
        for ( final accountId in accountDeltas.keys ) {
          final ref = _accounts(userId).doc(accountId);
          accounts[ref] = await transaction.get(ref);
        }

        final card = ( cardRef == null ) ? null : await transaction.get(cardRef);
        final category = ( categoryRef == null ) ? null : await transaction.get(categoryRef);
        final asset = ( assetRef == null ) ? null : await transaction.get(assetRef);

        // Every document is validated before the first write: nothing is written when one is missing.
        final accountsData = {
          for ( final entry in accounts.entries ) entry.key: _require(entry.value, accountNotFoundKey),
        };
        final cardData = ( card == null ) ? null : _require(card, cardNotFoundKey);
        final categoryData = ( category == null ) ? null : _require(category, categoryNotFoundKey);
        if ( categoryData != null ) {
          _requireCategoryCoin(categoryData, release);
        }
        final assetPosition = ( asset == null ) ? null : _assetPosition(_require(asset, assetNotFoundKey), release);
        if ( release.type.isInvestment ) {
          _requireCommonAccount(accountsData.values.first);
        }
        final invoice = ( cardData == null ) ? null : await _openInvoice(transaction, userId, cardData, release);

        for ( final entry in accountsData.entries ) {
          transaction.update(entry.key, {
            "amount": ( entry.value["amount"] as int ) + ( accountDeltas[entry.key.id] ?? 0 ),
            "updated_at": updatedAt,
          });
        }

        if ( cardRef != null && cardData != null ) {
          transaction.update(cardRef, _spentJson(cardData, release.cardDelta, updatedAt));
        }

        if ( invoice != null ) {
          _writeInvoice(transaction, invoice, release.cardDelta, updatedAt);
        }

        if ( categoryRef != null && categoryData != null ) {
          transaction.update(categoryRef, _spentJson(categoryData, release.categoryDelta, updatedAt));
        }

        if ( assetRef != null && assetPosition != null ) {
          transaction.update(assetRef, {
            "amount": assetPosition.amount,
            "qtd_stock": assetPosition.quantity,
            "updated_at": updatedAt,
          });
        }

        transaction.set(_releases(userId, release.monthKey).doc(release.id), {
          ...release.toJson(),
          if ( invoice != null ) "invoice_id": invoice.invoice.id,
        });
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

  /// Replaces [previous] by [release] (same id and kind). A date in another month moves the document
  /// to that month and changes the categories of both.
  @override
  Future<void> updateRelease( ReleaseModel previous, ReleaseModel release ) => _replaceRelease("updateRelease", previous, release);

  /// Deletes the release and undoes its effects.
  @override
  Future<void> deleteRelease( ReleaseModel release ) => _replaceRelease("deleteRelease", release, null);

  /// Undoes the effects of the stored release and applies the ones of [next] (none when it is being
  /// deleted) in a single transaction. The effects come from the stored document, never from the
  /// copy in memory, which may be old.
  Future<void> _replaceRelease( String operation, ReleaseModel release, ReleaseModel? next ) async {
    try {
      final userId = utils.validateUser(moduleName);
      final updatedAt = DateTime.now().toUtc().toIso8601String();

      await db.runTransaction<void>(( transaction ) async {
        final releaseRef = _releases(userId, release.monthKey).doc(release.id);
        final releaseData = _require(await transaction.get(releaseRef), changedKey);
        final previous = ReleaseModel.fromJson(releaseData);
        if ( !previous.type.isEditable || ( next != null && next.type != previous.type ) ) {
          throw GeneralException(notEditableKey);
        }

        // Every read happens before the writes (Firestore transaction rule).
        final effects = ReleaseEffects.replacing(previous, next);
        final updates = <DocumentReference<Map<String, dynamic>>, Map<String, dynamic>>{};

        for ( final MapEntry(key: id, value: delta) in effects.accounts.entries ) {
          final ref = _accounts(userId).doc(id);
          final data = _require(await transaction.get(ref), accountNotFoundKey);
          _requireActive(data["is_blocked"] != true);
          if ( delta != 0 ) {
            updates[ref] = { "amount": ( data["amount"] as int ) + delta, "updated_at": updatedAt };
          }
        }

        final cards = <String, Map<String, dynamic>>{};
        for ( final MapEntry(key: id, value: delta) in effects.cards.entries ) {
          final ref = _cards(userId).doc(id);
          final data = _require(await transaction.get(ref), cardNotFoundKey);
          _requireActive(data["is_active"] == true);
          cards[id] = data;
          if ( delta != 0 ) {
            updates[ref] = _spentJson(data, delta, updatedAt);
          }
        }

        for ( final MapEntry(key: ( monthKey, id ), value: delta) in effects.categories.entries ) {
          final ref = _categories(userId, monthKey).doc(id);
          final data = _require(await transaction.get(ref), categoryNotFoundKey);
          for ( final item in [previous, if ( next != null ) next] ) {
            if ( item.monthKey == monthKey && item.categoryId == id ) {
              _requireCategoryCoin(data, item);
            }
          }
          if ( delta != 0 ) {
            updates[ref] = _spentJson(data, delta, updatedAt);
          }
        }

        final previousInvoice = await _invoiceOf(transaction, userId, previous);
        final isLocked = previous.isCredit && ( previousInvoice == null || previousInvoice.invoice.isLocked(_clock.now()) );
        if ( isLocked && ( next == null || !next.hasSameCharge(previous) ) ) {
          throw GeneralException(invoiceClosedKey);
        }

        // A purchase that stays in the same card stays in its invoice; in another card, it goes to
        // the open invoice of that card.
        final keepsInvoice = next != null && next.isCredit && previous.isCredit && next.cardId == previous.cardId;
        final nextCard = ( next != null && next.isCredit && !keepsInvoice ) ? cards[next.cardId] : null;
        final nextInvoice = ( next == null || nextCard == null ) ? null : await _openInvoice(transaction, userId, nextCard, next);
        final invoiceId = ( keepsInvoice ) ? previous.invoiceId : nextInvoice?.invoice.id ?? "";

        for ( final entry in updates.entries ) {
          transaction.update(entry.key, entry.value);
        }

        if ( previousInvoice != null ) {
          _writeInvoice(transaction, previousInvoice, ( keepsInvoice ? next.cardDelta : 0 ) - previous.cardDelta, updatedAt);
        }

        if ( nextInvoice != null && next != null ) {
          _writeInvoice(transaction, nextInvoice, next.cardDelta, updatedAt);
        }

        if ( next == null || next.monthKey != previous.monthKey ) {
          transaction.delete(releaseRef);
        }

        if ( next != null ) {
          transaction.set(_releases(userId, next.monthKey).doc(previous.id), {
            ...next.toJson(),
            "id": previous.id,
            if ( invoiceId.isNotEmpty ) "invoice_id": invoiceId,
            "created_at": releaseData["created_at"],
            "updated_at": updatedAt,
          });
        }
      });

    } on UnauthorizedException {
      rethrow;
    } on GeneralException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("${operation}_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("${operation}_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// Invoice of an expense paid with credit, or null when it has none.
  Future<_InvoiceRead?> _invoiceOf( Transaction transaction, String userId, ReleaseModel release ) async {
    if ( !release.isCredit || release.invoiceId.isEmpty ) {
      return null;
    }

    final ref = _invoices(userId).doc(release.invoiceId);
    final data = ( await transaction.get(ref) ).data();
    return ( data == null ) ? null : ( ref: ref, invoice: InvoiceModel.fromJson(data), isNew: false );
  }

  /// Open invoice of the card, where every new purchase goes, even with an old date (the total of a
  /// closed invoice never changes). The next month is tried when the days of the card changed and
  /// the invoice of the month is already closed or paid.
  Future<_InvoiceRead> _openInvoice( Transaction transaction, String userId, Map<String, dynamic> card, ReleaseModel release ) async {
    final now = _clock.now();
    final closedDay = card["closed_date"] as int;
    final month = InvoiceCalculator.openMonth(now, closedDay: closedDay);

    for ( final candidate in [month, DateTime(month.year, month.month + 1)] ) {
      final empty = InvoiceModel.fromEntity(InvoiceCalculator.create(
        cardId: release.cardId,
        month: candidate,
        closedDay: closedDay,
        dueDay: card["due_date"] as int,
        coin: release.coin,
      ));
      final ref = _invoices(userId).doc(empty.id);
      final data = ( await transaction.get(ref) ).data();
      if ( data == null ) {
        return ( ref: ref, invoice: empty, isNew: true );
      }

      final invoice = InvoiceModel.fromJson(data);
      if ( !invoice.isLocked(now) ) {
        // The card was linked to an account in another currency: the amounts cannot be added.
        if ( invoice.coin.acronym != release.coin.acronym ) {
          break;
        }

        return ( ref: ref, invoice: invoice, isNew: false );
      }
    }

    throw GeneralException(invoiceUnavailableKey);
  }

  void _writeInvoice( Transaction transaction, _InvoiceRead read, int delta, String updatedAt ) {
    if ( read.isNew ) {
      transaction.set(read.ref, { ...read.invoice.toJson(), "amount": delta });
      return;
    }

    if ( delta != 0 ) {
      transaction.update(read.ref, { "amount": read.invoice.amount + delta, "updated_at": updatedAt });
    }
  }

  /// A release of an inactive account or card is never changed.
  void _requireActive( bool isActive ) {
    if ( !isActive ) {
      throw GeneralException(inactiveKey);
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

  /// Investment releases of a budget month ([monthKey], e.g. "2026-11"), used by the analysis.
  /// Filtered by a single field: served by the automatic index, without a composite one.
  @override
  Future<List<ReleaseModel>> getMonthInvestments( String monthKey ) async {
    try {
      final userId = utils.validateUser(moduleName);

      final snapshot = await _releases(userId, monthKey)
        .where("type", isEqualTo: ReleaseTypeEnum.investment.name)
        .get();

      return snapshot.docs
          .map((doc) => ReleaseModel.fromJson(doc.data()))
          .toList();

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("getMonthInvestments_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("getMonthInvestments_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// New position of the asset of an investment. The asset must be in the currency the release was
  /// prepared for and hold enough to be sold (validated again here with the current values).
  InvestmentPosition _assetPosition( Map<String, dynamic> data, ReleaseModel release ) {
    if ( data["is_investment_account"] != true || data["is_blocked"] == true ) {
      throw GeneralException(invalidAccountsKey);
    }

    final assetCoin = ( data["coin_acronym"] as String? ?? "" ).trim();
    if ( assetCoin != release.assetCoin?.acronym ) {
      throw GeneralException(assetCoinMismatchKey);
    }

    final position = InvestmentCalculator.apply(
      operation: release.operation,
      position: InvestmentPosition(
        amount: data["amount"] as int,
        quantity: ( data["qtd_stock"] as num ).toDouble(),
      ),
      value: release.assetAmount,
      quantity: release.quantity,
      hasQuantity: data["has_qtd_stock"] as bool,
    );

    if ( position == null ) {
      throw GeneralException(assetPositionKey);
    }

    return position;
  }

  /// An investment is paid by (or paid into) a common account, never by an investment account.
  void _requireCommonAccount( Map<String, dynamic> data ) {
    if ( data["is_investment_account"] == true ) {
      throw GeneralException(invalidAccountsKey);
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
