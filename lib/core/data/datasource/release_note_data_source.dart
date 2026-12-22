import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/release_note_model.dart';
import 'package:ithring_vest/core/domain/entities/release_note_entity.dart';
import 'package:ithring_vest/session.dart';

abstract class ReleaseNoteDataSource {
  Future<List<ReleaseNoteModel>> getReleaseNotes( String languageCode );
}

/// Release notes shipped with the app (`assets/release_notes/{language}.json`), newest version first.
@Injectable(as: ReleaseNoteDataSource)
class ReleaseNoteDataSourceImpl implements ReleaseNoteDataSource {
  final AssetBundle bundle;
  ReleaseNoteDataSourceImpl( this.bundle );

  static const String fallbackLanguage = "en";
  static const Set<String> supportedLanguages = { "pt", fallbackLanguage };

  static String pathOf( String languageCode ) {
    final language = supportedLanguages.contains(languageCode) ? languageCode : fallbackLanguage;
    return "assets/release_notes/$language.json";
  }

  @override
  Future<List<ReleaseNoteModel>> getReleaseNotes( String languageCode ) async {
    try {
      final content = await bundle.loadString(pathOf(languageCode));
      final json = jsonDecode(content) as Map<String, dynamic>;
      return ( json["versions"] as List<dynamic> )
        .map((version) => ReleaseNoteModel.fromJson(version as Map<String, dynamic>))
        .toList()
        ..sort((a, b) => ReleaseNoteEntity.compareVersions(b.version, a.version));

    } catch (e, st) {
      Session.crash.onError("getReleaseNotes_error", error: e, stackTrace: st);
      throw GeneralException("toast.error.general");
    }
  }
}
