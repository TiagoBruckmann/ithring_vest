import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/financial_health_record_model.dart';
import 'package:ithring_vest/session.dart';

abstract class FinancialHealthDataSource {
  Future<List<FinancialHealthRecordModel>> getRecords({ required String fromMonthKey });
  Future<void> saveRecord( FinancialHealthRecordModel record );
}

/// History of the financial health evaluations: `financial_health/{uid}/{uid}/{yyyy-MM}`, one
/// document per budget month.
@Injectable(as: FinancialHealthDataSource)
class FinancialHealthDataSourceImpl implements FinancialHealthDataSource {
  final FirebaseFirestore db;
  final FirebaseUtils utils;
  FinancialHealthDataSourceImpl( this.db, this.utils );

  static const moduleName = "FinancialHealth";

  CollectionReference<Map<String, dynamic>> _records( String userId ) => db.collection("financial_health").doc(userId).collection(userId);

  /// Records from [fromMonthKey] (yyyy-MM) on, oldest first.
  @override
  Future<List<FinancialHealthRecordModel>> getRecords({ required String fromMonthKey }) async {
    try {
      final userId = utils.validateUser(moduleName);
      final snapshot = await _records(userId)
          .where("month_key", isGreaterThanOrEqualTo: fromMonthKey)
          .orderBy("month_key")
          .get();

      return snapshot.docs.map((doc) => FinancialHealthRecordModel.fromJson(doc.data())).toList();

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("getFinancialHealthRecords_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("getFinancialHealthRecords_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  @override
  Future<void> saveRecord( FinancialHealthRecordModel record ) async {
    try {
      final userId = utils.validateUser(moduleName);
      await _records(userId).doc(record.monthKey).set(record.toJson());

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("saveFinancialHealthRecord_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("saveFinancialHealthRecord_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }
}
