import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/invoice_model.dart';
import 'package:ithring_vest/session.dart';

abstract class InvoiceDataSource {
  Future<InvoiceModel?> getInvoice( String id );
}

/// Invoices of the credit cards: `invoices/{uid}/{uid}/{cardId}_{yyyy-MM}`. They are written
/// together with the releases (see `ReleaseDataSource`).
@Injectable(as: InvoiceDataSource)
class InvoiceDataSourceImpl implements InvoiceDataSource {
  final FirebaseFirestore db;
  final FirebaseUtils utils;
  InvoiceDataSourceImpl( this.db, this.utils );

  static const moduleName = "Invoices";

  /// The invoice, or null when it does not exist.
  @override
  Future<InvoiceModel?> getInvoice( String id ) async {
    try {
      final userId = utils.validateUser(moduleName);
      final snapshot = await db.collection("invoices").doc(userId).collection(userId).doc(id).get();
      final data = snapshot.data();
      return ( data == null ) ? null : InvoiceModel.fromJson(data);

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("getInvoice_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("getInvoice_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }
}
