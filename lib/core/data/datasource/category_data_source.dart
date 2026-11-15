import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/category_model.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/session.dart';

abstract class CategoryDataSource {
  Future<List<CategoryModel>> getDefaultCategories();
  Future<List<CategoryModel>> getUserCategories( { String? monthKey } );
  Future<void> createUserCategories( List<CategoryModel> categories, { Map<String, dynamic>? userStatus } );
  Future<void> createUserCategory( CategoryModel category );
  Future<void> updateUserCategories( List<CategoryModel> categories, { Map<String, dynamic>? userStatus } );
  Future<void> updateUserCategory( Map<String, dynamic> json );
  Future<void> deleteUserCategory( String categoryId );
}

@Injectable(as: CategoryDataSource)
class CategoryDataSourceImpl implements CategoryDataSource {
  final FirebaseFirestore db;
  final FirebaseUtils utils;
  final AppClock _clock;
  CategoryDataSourceImpl( this.db, this.utils, this._clock );

  static const moduleName = "Categories";
  static const int _batchLimit = 500;

  /// [monthKey] (yyyy-MM) defaults to the current budget month.
  CollectionReference<Map<String, dynamic>> _categories( String userId, { String? monthKey } ) => db.collection("categories").doc(monthKey ?? _currentMonthKey()).collection(userId);

  @override
  Future<List<CategoryModel>> getDefaultCategories() async {
    try {
      final snapshot = await db.collection("default_categories").get();
      return snapshot.docs
          .map((doc) => CategoryModel.fromJson(doc.data()))
          .toList()
          ..sort((a, b) => _getCategoryPriority(a).compareTo(_getCategoryPriority(b)));

    } on FirebaseException catch (e, st) {
      Session.crash.onError("getDefaultCategories_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("getDefaultCategories_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  @override
  Future<List<CategoryModel>> getUserCategories( { String? monthKey } ) async {
    try {
      final userId = utils.validateUser(moduleName);

      final snapshot = await _categories(userId, monthKey: monthKey).get();
      return snapshot.docs
          .map((doc) => CategoryModel.fromJson(doc.data()))
          .toList()
          ..sort((a, b) => _getCategoryPriority(a).compareTo(_getCategoryPriority(b)));

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("getUserCategories_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("getUserCategories_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// [userStatus], when informed, updates the register step together with the last batch.
  @override
  Future<void> createUserCategories( List<CategoryModel> categories, { Map<String, dynamic>? userStatus } ) async {
    try {
      final userId = utils.validateUser(moduleName);
      await _writeInBatches(
        userId,
        categories,
        ( batch, docRef, category ) => batch.set(docRef, category.toJson()),
        userStatus: userStatus,
      );

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("createUserCategories_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("createUserCategories_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  @override
  Future<void> createUserCategory( CategoryModel category ) async {
    try {
      final userId = utils.validateUser(moduleName);
      await _categories(userId).doc(category.id).set(category.toJson());

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("createUserCategory_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("createUserCategory_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// [userStatus], when informed, updates the register step together with the last batch.
  @override
  Future<void> updateUserCategories( List<CategoryModel> categories, { Map<String, dynamic>? userStatus } ) async {
    try {
      final userId = utils.validateUser(moduleName);
      await _writeInBatches(
        userId,
        categories,
        ( batch, docRef, category ) => batch.update(docRef, category.updateJson()),
        userStatus: userStatus,
      );

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("updateUserCategories_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("updateUserCategories_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  @override
  Future<void> updateUserCategory( Map<String, dynamic> json ) async {
    try {
      final userId = utils.validateUser(moduleName);
      await _categories(userId).doc(json["id"] as String).update(json);

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("updateUserCategory_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("updateUserCategory_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  /// Deletes the category of the current budget month.
  @override
  Future<void> deleteUserCategory( String categoryId ) async {
    try {
      final userId = utils.validateUser(moduleName);
      await _categories(userId).doc(categoryId).delete();

    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("deleteUserCategory_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("deleteUserCategory_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  Future<void> _writeInBatches(
    String userId,
    List<CategoryModel> categories,
    void Function( WriteBatch batch, DocumentReference<Map<String, dynamic>> docRef, CategoryModel category ) write,
    { Map<String, dynamic>? userStatus }
  ) async {
    final collection = _categories(userId);

    // Keeps one slot free in the last batch for the user status update.
    for ( int i = 0; i < categories.length || i == 0; i += _batchLimit - 1 ) {
      final end = ( i + _batchLimit - 1 < categories.length ) ? i + _batchLimit - 1 : categories.length;
      final WriteBatch batch = db.batch();

      for ( int j = i; j < end; j++ ) {
        write(batch, collection.doc(categories[j].id), categories[j]);
      }

      if ( userStatus != null && end == categories.length ) {
        batch.update(db.collection("users").doc(userId), userStatus);
      }

      await batch.commit();

      if ( end == categories.length ) {
        break;
      }
    }
  }

  /// Budget month of the user (local time), used as the categories document key.
  String _currentMonthKey() {
    final dateNow = _clock.now();
    return "${dateNow.year}-${Session.utils.parseNumberLessThan10(dateNow.month)}";
  }

  int _getCategoryPriority( CategoryModel category ) {
    if ( category.isEssentialExpense ) return 0; // 1º
    if ( !category.isRevenue ) return 1; // 2º
    return 2; // 3º (is_revenue == true)
  }

}
