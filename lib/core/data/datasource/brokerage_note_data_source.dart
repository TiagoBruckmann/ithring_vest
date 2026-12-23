import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/brokerage_import_batch_model.dart';
import 'package:ithring_vest/core/data/parsers/brokerage_note_parser.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/source/local/pdf_text_reader.dart';
import 'package:ithring_vest/core/domain/usecases/investment_calculator.dart';
import 'package:ithring_vest/session.dart';

abstract class BrokerageNoteDataSource {
  Future<List<BrokerageNoteEntity>> readNotes( Uint8List bytes, { String? password } );
  Future<void> importNote( BrokerageImportBatchModel batch );
}

@Injectable(as: BrokerageNoteDataSource)
class BrokerageNoteDataSourceImpl implements BrokerageNoteDataSource {
  final FirebaseFirestore db;
  final FirebaseUtils utils;
  final PdfTextReader _reader;
  BrokerageNoteDataSourceImpl( this.db, this.utils, this._reader );

  static const moduleName = "BrokerageNotes";

  static const String passwordKey = "toast.error.brokerage_note_password";
  static const String unreadableKey = "toast.error.brokerage_note_unreadable";
  static const String duplicatedKey = "toast.error.brokerage_note_duplicated";
  static const String settlementAccountKey = "toast.error.brokerage_note_settlement_account";
  static const String assetKey = "toast.error.brokerage_note_asset";
  static const String positionKey = "toast.error.brokerage_note_position";

  CollectionReference<Map<String, dynamic>> _notes( String userId ) => db.collection("brokerage_notes").doc(userId).collection(userId);

  CollectionReference<Map<String, dynamic>> _accounts( String userId ) => db.collection("accounts").doc(userId).collection(userId);

  CollectionReference<Map<String, dynamic>> _releases( String userId, String monthKey ) => db.collection("releases").doc(monthKey).collection(userId);

  /// Notes found in the PDF. The text of the note never leaves this method: a failure is reported
  /// without it (the note has names, documents and values).
  @override
  Future<List<BrokerageNoteEntity>> readNotes( Uint8List bytes, { String? password } ) async {
    final List<String> pages;
    try {
      pages = await _reader.readPages(bytes, password: password);
    } on PdfPasswordRequired {
      throw InvalidResponseExceptions(passwordKey);
    } catch (e, st) {
      // A damaged or unsupported file: only the type of the error is reported.
      Session.crash.onError("readNotes_pdf", error: e.runtimeType.toString(), stackTrace: st);
      throw InvalidResponseExceptions(unreadableKey);
    }

    // An unknown layout (or a note without the expected totals) is not read.
    final notes = BrokerageNoteParser.parse(pages);
    if ( notes.isEmpty ) {
      throw InvalidResponseExceptions(unreadableKey);
    }

    return notes;
  }

  /// Saves the note with its effects in a single transaction: the new assets, the position of
  /// every asset (recalculated from the current values), the investment releases, the balance of
  /// the settlement account and the note document, whose deterministic id refuses a second import.
  @override
  Future<void> importNote( BrokerageImportBatchModel batch ) async {
    try {
      final userId = utils.validateUser(moduleName);
      final updatedAt = DateTime.now().toUtc().toIso8601String();
      final coin = batch.settlementAccount.coinAcronym;
      final newAssets = { for ( final asset in batch.assetModels ) asset.id: asset };
      final releases = batch.releaseModels;

      await db.runTransaction<void>(( transaction ) async {
        final noteRef = _notes(userId).doc(batch.note.id);
        final accountRef = _accounts(userId).doc(batch.settlementAccount.id);
        final existingIds = {
          for ( final release in releases )
            if ( !newAssets.containsKey(release.assetAccountId) ) release.assetAccountId,
        };

        // Every read happens before the writes (Firestore transaction rule).
        final note = await transaction.get(noteRef);
        final account = await transaction.get(accountRef);
        final existing = {
          for ( final id in existingIds ) id: await transaction.get(_accounts(userId).doc(id)),
        };

        if ( note.exists ) {
          throw GeneralException(duplicatedKey);
        }

        final accountData = account.data();
        if ( accountData == null || accountData["is_investment_account"] == true || accountData["is_blocked"] == true || accountData["coin_acronym"] != coin ) {
          throw GeneralException(settlementAccountKey);
        }

        final positions = <String, InvestmentPosition>{};
        final hasQuantity = <String, bool>{};
        for ( final entry in existing.entries ) {
          final data = entry.value.data();
          if ( data == null || data["is_investment_account"] != true || data["is_blocked"] == true || data["coin_acronym"] != coin ) {
            throw GeneralException(assetKey);
          }

          positions[entry.key] = InvestmentPosition(amount: data["amount"] as int, quantity: ( data["qtd_stock"] as num ).toDouble());
          hasQuantity[entry.key] = data["has_qtd_stock"] as bool;
        }
        for ( final asset in newAssets.values ) {
          positions[asset.id] = const InvestmentPosition(amount: 0, quantity: 0);
          hasQuantity[asset.id] = asset.hasQtdStock;
        }

        // The releases come in the order they are applied (purchases before sales).
        for ( final release in releases ) {
          final position = InvestmentCalculator.apply(
            operation: release.operation,
            position: positions[release.assetAccountId] ?? const InvestmentPosition(amount: 0, quantity: 0),
            value: release.assetAmount,
            quantity: release.quantity,
            hasQuantity: hasQuantity[release.assetAccountId] ?? false,
          );
          if ( position == null ) {
            throw GeneralException(positionKey);
          }

          positions[release.assetAccountId] = position;
        }

        for ( final asset in newAssets.values ) {
          final position = positions[asset.id];
          transaction.set(_accounts(userId).doc(asset.id), {
            ...asset.toJson(),
            "amount": position?.amount ?? 0,
            "qtd_stock": position?.quantity ?? 0,
          });
        }

        for ( final id in existingIds ) {
          final position = positions[id];
          transaction.update(_accounts(userId).doc(id), {
            "amount": position?.amount ?? 0,
            "qtd_stock": position?.quantity ?? 0,
            "updated_at": updatedAt,
          });
        }

        transaction.update(accountRef, {
          "amount": ( accountData["amount"] as int ) + batch.note.netAmount,
          "updated_at": updatedAt,
        });

        for ( final release in releases ) {
          transaction.set(_releases(userId, release.monthKey).doc(release.id), release.toJson());
        }

        transaction.set(noteRef, batch.noteJson());
      });

    } on UnauthorizedException {
      rethrow;
    } on GeneralException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("importNote_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("importNote_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }
}
