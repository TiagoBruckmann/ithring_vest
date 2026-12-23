import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/brokerage_note_data_source.dart';
import 'package:ithring_vest/core/data/datasource/brokerage_ticker_local_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/data/model/brokerage_import_batch_model.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_batch.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class BrokerageNoteRepo {
  Future<Either<Failure, List<BrokerageNoteEntity>>> readNotes( Uint8List bytes, { String? password } );
  Future<Either<Failure, void>> importNote( BrokerageImportBatch batch );
  Future<Map<String, String>> getTickers();
  Future<void> saveTickers( Map<String, String> tickers );
  Future<void> clearTickers();
}

@Injectable(as: BrokerageNoteRepo)
class BrokerageNoteRepoImpl implements BrokerageNoteRepo {
  final BrokerageNoteDataSource _dataSource;
  final BrokerageTickerLocalDataSource _tickers;
  BrokerageNoteRepoImpl( this._dataSource, this._tickers );

  @override
  Future<Either<Failure, List<BrokerageNoteEntity>>> readNotes( Uint8List bytes, { String? password } ) async {
    try {
      return right(await _dataSource.readNotes(bytes, password: password));
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> importNote( BrokerageImportBatch batch ) async {
    try {
      await _dataSource.importNote(BrokerageImportBatchModel.fromEntity(batch));
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  /// The ticker memory is only a suggestion: a failure returns no suggestion.
  @override
  Future<Map<String, String>> getTickers() async {
    try {
      return await _tickers.getTickers();
    } catch (_) {
      return {};
    }
  }

  /// A failure only loses the suggestion: the import was already saved.
  @override
  Future<void> saveTickers( Map<String, String> tickers ) async {
    try {
      await _tickers.saveTickers(tickers);
    } catch (_) {
      return;
    }
  }

  @override
  Future<void> clearTickers() async {
    try {
      await _tickers.clear();
    } catch (_) {
      return;
    }
  }
}
