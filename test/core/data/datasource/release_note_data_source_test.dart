import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/release_note_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/domain/entities/release_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_note_item_entity.dart';

import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/release_note_fixtures.dart';

/// Serves [files] by asset path; any other path fails like a missing asset.
class _FakeBundle extends CachingAssetBundle {
  final Map<String, String> files;
  final List<String> requested = [];
  _FakeBundle( this.files );

  @override
  Future<ByteData> load( String key ) => throw UnimplementedError();

  @override
  Future<String> loadString( String key, { bool cache = true } ) async {
    requested.add(key);
    final content = files[key];
    if ( content == null ) {
      throw StateError("Unable to load asset: $key");
    }

    return content;
  }
}

/// Models compare by type: rebuilds them as entities to compare with the fixtures.
List<ReleaseNoteEntity> asEntities( List<ReleaseNoteEntity> notes ) {
  return [
    for ( final note in notes )
      ReleaseNoteEntity(
        version: note.version,
        items: [ for ( final item in note.items ) ReleaseNoteItemEntity(type: item.type, text: item.text) ],
      ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  group( 'ReleaseNoteDataSourceImpl.pathOf', () {
    test( 'should use the file of a supported language and English for the others', () {
      expect(ReleaseNoteDataSourceImpl.pathOf("pt"), "assets/release_notes/pt.json");
      expect(ReleaseNoteDataSourceImpl.pathOf("en"), "assets/release_notes/en.json");
      expect(ReleaseNoteDataSourceImpl.pathOf("es"), "assets/release_notes/en.json");
    } );
  } );

  group( 'ReleaseNoteDataSourceImpl.getReleaseNotes', () {
    test( 'should return the versions of the language, newest first', () async {
      // Arrange
      final bundle = _FakeBundle({ "assets/release_notes/pt.json": releaseNotesJson });

      // Act
      final result = await ReleaseNoteDataSourceImpl(bundle).getReleaseNotes("pt");

      // Assert
      expect(asEntities(result), releaseNotes);
      expect(bundle.requested, ["assets/release_notes/pt.json"]);
    } );

    test( 'should throw a general exception when the file is missing', () async {
      // Arrange
      final bundle = _FakeBundle({});

      // Act / Assert
      await expectLater(
        ReleaseNoteDataSourceImpl(bundle).getReleaseNotes("en"),
        throwsA(isA<GeneralException>().having((e) => e.message, "message", "toast.error.general")),
      );
    } );

    test( 'should throw a general exception when the file is invalid', () async {
      // Arrange
      final bundle = _FakeBundle({ "assets/release_notes/en.json": '{ "versions": [ { "version": "1.0.0" } ] }' });

      // Act / Assert
      await expectLater(ReleaseNoteDataSourceImpl(bundle).getReleaseNotes("en"), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'Release notes shipped with the app', () {
    test( 'should be valid and have the same versions and changes in every language', () async {
      // Act
      final dataSource = ReleaseNoteDataSourceImpl(rootBundle);
      final pt = await dataSource.getReleaseNotes("pt");
      final en = await dataSource.getReleaseNotes("en");

      // Assert
      expect(pt, isNotEmpty);
      expect(en.map((note) => note.version), pt.map((note) => note.version));
      for ( final ( index, note ) in pt.indexed ) {
        expect(note.items, isNotEmpty, reason: "version ${note.version}");
        expect(en[index].items.map((item) => item.type), note.items.map((item) => item.type), reason: "version ${note.version}");
        expect(note.items.every((item) => item.text.trim().isNotEmpty), isTrue);
        expect(en[index].items.every((item) => item.text.trim().isNotEmpty), isTrue);
      }
    } );

    test( 'should have the notes of the version in the pubspec', () async {
      // Arrange
      final pubspec = File("pubspec.yaml").readAsStringSync();
      final version = RegExp(r'^version:\s*([0-9.]+)', multiLine: true).firstMatch(pubspec)?.group(1);

      // Act
      final pt = await ReleaseNoteDataSourceImpl(rootBundle).getReleaseNotes("pt");

      // Assert
      expect(version, isNotNull);
      expect(pt.any((note) => note.isVersion(version ?? "")), isTrue, reason: "add the notes of $version");
      expect(ReleaseNoteEntity.compareVersions(pt.first.version, pt.last.version), greaterThanOrEqualTo(0));
    } );
  } );
}
