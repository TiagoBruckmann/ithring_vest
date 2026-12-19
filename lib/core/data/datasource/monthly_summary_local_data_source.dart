import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/monthly_summary_model.dart';
import 'package:ithring_vest/session.dart';

/// Local cache (encrypted storage) of the totals of past budget months, so the analysis does not
/// read the categories of every month from Firestore each time it is opened. Only one user is
/// kept: a cache saved by another user is ignored.
abstract class MonthlySummaryLocalDataSource {
  Future<List<MonthlySummaryModel>> getSummaries();
  Future<void> saveSummaries( List<MonthlySummaryModel> summaries );
  Future<void> deleteMonth( String monthKey );
  Future<void> clear();
}

@Injectable(as: MonthlySummaryLocalDataSource)
class MonthlySummaryLocalDataSourceImpl implements MonthlySummaryLocalDataSource {
  final FlutterSecureStorage _storage;
  final FirebaseUtils _utils;
  MonthlySummaryLocalDataSourceImpl( this._storage, this._utils );

  static const moduleName = "MonthlySummary";
  static const storageKey = "monthly_summaries";

  /// Format of the cached summaries. Increase it whenever [MonthlySummaryModel] changes, so the
  /// caches saved by older versions are discarded instead of failing to load.
  /// 2: `investments` added to the summaries.
  /// 3: category counts and `has_releases` added (financial health), 6 complete months kept.
  static const int schemaVersion = 3;

  /// A cache that cannot be read is discarded (it is only a copy of the Firestore data).
  @override
  Future<List<MonthlySummaryModel>> getSummaries() async {
    try {
      final userId = _utils.validateUser(moduleName);
      final value = await _storage.read(key: storageKey);
      if ( value == null || value.trim().isEmpty ) {
        return [];
      }

      final json = jsonDecode(value) as Map<String, dynamic>;
      if ( json["uid"] != userId ) {
        return [];
      }

      // A cache saved in another format (e.g. before a new field) is expected after an update: it
      // is discarded without reporting an error, and the months are read again from Firestore.
      if ( json["version"] != schemaVersion ) {
        await _delete();
        return [];
      }

      return ( json["months"] as List<dynamic> )
          .map((month) => MonthlySummaryModel.fromJson(month as Map<String, dynamic>))
          .toList();

    } on UnauthorizedException {
      rethrow;
    } catch (e, st) {
      Session.crash.onError("getSummaries_error", error: e.runtimeType.toString(), stackTrace: st);
      await _delete();
      return [];
    }
  }

  /// Replaces the whole cache of the current user with [summaries].
  @override
  Future<void> saveSummaries( List<MonthlySummaryModel> summaries ) async {
    try {
      final userId = _utils.validateUser(moduleName);
      await _write(userId, summaries);

    } on UnauthorizedException {
      rethrow;
    } catch (e, st) {
      Session.crash.onError("saveSummaries_error", error: e.runtimeType.toString(), stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  @override
  Future<void> deleteMonth( String monthKey ) async {
    try {
      final summaries = await getSummaries();
      if ( summaries.every((summary) => summary.monthKey != monthKey) ) {
        return;
      }

      final userId = _utils.validateUser(moduleName);
      await _write(userId, summaries.where((summary) => summary.monthKey != monthKey).toList());

    } on UnauthorizedException {
      rethrow;
    } catch (e, st) {
      Session.crash.onError("deleteMonth_error", error: e.runtimeType.toString(), stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: storageKey);
    } catch (e, st) {
      Session.crash.onError("clear_error", error: e.runtimeType.toString(), stackTrace: st);
      throw GeneralException(e.toString());
    }
  }

  Future<void> _write( String userId, List<MonthlySummaryModel> summaries ) async {
    final value = jsonEncode({
      "version": schemaVersion,
      "uid": userId,
      "months": summaries.map((summary) => summary.toJson()).toList(),
    });
    await _storage.write(key: storageKey, value: value);
  }

  Future<void> _delete() async {
    try {
      await _storage.delete(key: storageKey);
    } catch (e, st) {
      Session.crash.onError("deleteSummaries_error", error: e.runtimeType.toString(), stackTrace: st);
    }
  }
}
