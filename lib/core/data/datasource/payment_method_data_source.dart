import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/payment_method_model.dart';
import 'package:ithring_vest/session.dart';

abstract class PaymentMethodDataSource {
  Future<List<PaymentMethodModel>> getPaymentMethods();
}

/// Default collection `payment_methods` (read-only in the app, maintained by the liquibase).
@Injectable(as: PaymentMethodDataSource)
class PaymentMethodDataSourceImpl implements PaymentMethodDataSource {
  final FirebaseFirestore db;
  PaymentMethodDataSourceImpl( this.db );

  @override
  Future<List<PaymentMethodModel>> getPaymentMethods() async {
    try {
      final snapshot = await db.collection("payment_methods").get();
      return snapshot.docs
          .map((doc) => PaymentMethodModel.fromJson(doc.data()))
          .toList()
          ..sort((a, b) => a.displayPriority.compareTo(b.displayPriority));

    } on FirebaseException catch (e, st) {
      Session.crash.onError("getPaymentMethods_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("getPaymentMethods_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }
}
