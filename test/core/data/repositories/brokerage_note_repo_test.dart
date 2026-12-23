import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/brokerage_import_batch_model.dart';
import 'package:ithring_vest/core/data/repositories/brokerage_note_repo.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_batch.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/brokerage_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockBrokerageNoteDataSource dataSource;
  late MockBrokerageTickerLocalDataSource tickers;
  late BrokerageNoteRepoImpl repo;

  final bytes = Uint8List.fromList([1]);
  final batch = BrokerageImportBatch(note: buildBrokerageNote(), settlementAccount: buildAccount(), newAssets: const [], releases: const [], items: const [], fees: const []);

  setUpAll( () {
    registerFallbackValue(BrokerageImportBatchModel.fromEntity(batch));
  } );

  setUp( () {
    dataSource = MockBrokerageNoteDataSource();
    tickers = MockBrokerageTickerLocalDataSource();
    repo = BrokerageNoteRepoImpl(dataSource, tickers);
  } );

  group( 'BrokerageNoteRepoImpl.readNotes', () {
    test( 'should return the notes read by the data source', () async {
      when(() => dataSource.readNotes(bytes, password: "1")).thenAnswer((_) async => [buildBrokerageNote()]);

      expect(( await repo.readNotes(bytes, password: "1") ).getRight().toNullable(), [buildBrokerageNote()]);
    } );

    test( 'should convert an exception into a failure', () async {
      when(() => dataSource.readNotes(bytes)).thenThrow(InvalidResponseExceptions("toast.error.brokerage_note_unreadable"));

      final failure = ( await repo.readNotes(bytes) ).getLeft().toNullable();
      expect(failure, isA<InvalidResponseFailure>().having((failure) => failure.message, "message", "toast.error.brokerage_note_unreadable"));
    } );
  } );

  group( 'BrokerageNoteRepoImpl.importNote', () {
    test( 'should save the batch as models', () async {
      when(() => dataSource.importNote(any())).thenAnswer((_) async {});

      expect(( await repo.importNote(batch) ).isRight(), isTrue);
      expect(verify(() => dataSource.importNote(captureAny())).captured.single, isA<BrokerageImportBatchModel>());
    } );

    test( 'should convert an exception into a failure', () async {
      when(() => dataSource.importNote(any())).thenThrow(GeneralException("toast.error.brokerage_note_duplicated"));

      final failure = ( await repo.importNote(batch) ).getLeft().toNullable();
      expect(failure, isA<GeneralFailure>().having((failure) => failure.message, "message", "toast.error.brokerage_note_duplicated"));
    } );
  } );

  group( 'BrokerageNoteRepoImpl tickers', () {
    test( 'should read, save and clear the tickers', () async {
      when(() => tickers.getTickers()).thenAnswer((_) async => {"A": "B"});
      when(() => tickers.saveTickers(any())).thenAnswer((_) async {});
      when(() => tickers.clear()).thenAnswer((_) async {});

      expect(await repo.getTickers(), {"A": "B"});
      await repo.saveTickers({"C": "D"});
      await repo.clearTickers();

      verify(() => tickers.saveTickers({"C": "D"})).called(1);
      verify(() => tickers.clear()).called(1);
    } );

    test( 'should ignore the failures of the ticker memory', () async {
      when(() => tickers.getTickers()).thenThrow(UnauthorizedException("x"));
      when(() => tickers.saveTickers(any())).thenThrow(UnauthorizedException("x"));
      when(() => tickers.clear()).thenThrow(StateError("x"));

      expect(await repo.getTickers(), isEmpty);
      await repo.saveTickers({"C": "D"});
      await repo.clearTickers();
    } );
  } );
}
