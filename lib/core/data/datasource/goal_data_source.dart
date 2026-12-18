import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/goal_model.dart';
import 'package:ithring_vest/session.dart';

abstract class GoalDataSource {
  Future<List<GoalModel>> getGoals();
  Future<void> createGoal( Map<String, dynamic> goal );
  Future<void> updateGoal( Map<String, dynamic> goal );
  Future<void> deleteGoal( String goalId );
}

/// Financial goals of the user: `goals/{uid}/{uid}/{id}`.
@Injectable(as: GoalDataSource)
class GoalDataSourceImpl implements GoalDataSource {
  final FirebaseFirestore db;
  final FirebaseUtils utils;
  GoalDataSourceImpl( this.db, this.utils );

  static const moduleName = "Goal";

  CollectionReference<Map<String, dynamic>> _goals( String userId ) => db.collection("goals").doc(userId).collection(userId);

  @override
  Future<List<GoalModel>> getGoals() async {
    return _run("getGoals", () async {
      final userId = utils.validateUser(moduleName);
      final snapshot = await _goals(userId).get();
      return snapshot.docs.map((doc) => GoalModel.fromJson(doc.data())).toList();
    });
  }

  @override
  Future<void> createGoal( Map<String, dynamic> goal ) async {
    return _run("createGoal", () async {
      final userId = utils.validateUser(moduleName);
      await _goals(userId).doc(goal["id"] as String).set(goal);
    });
  }

  @override
  Future<void> updateGoal( Map<String, dynamic> goal ) async {
    return _run("updateGoal", () async {
      final userId = utils.validateUser(moduleName);
      await _goals(userId).doc(goal["id"] as String).update(goal);
    });
  }

  @override
  Future<void> deleteGoal( String goalId ) async {
    return _run("deleteGoal", () async {
      final userId = utils.validateUser(moduleName);
      await _goals(userId).doc(goalId).delete();
    });
  }

  Future<T> _run<T>( String operation, Future<T> Function() action ) async {
    try {
      return await action();
    } on UnauthorizedException {
      rethrow;
    } on FirebaseException catch (e, st) {
      Session.crash.onError("${operation}_FirebaseException", error: e, stackTrace: st);
      throw ServerExceptions(e.message ?? e.toString());
    } catch (e, st) {
      Session.crash.onError("${operation}_error", error: e, stackTrace: st);
      throw GeneralException(e.toString());
    }
  }
}
