import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_plan.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/source/local/document_picker.dart';
import 'package:ithring_vest/core/domain/usecases/brokerage_note_calculator.dart';
import 'package:ithring_vest/core/domain/usecases/brokerage_note_use_case.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_data_loader.dart';

part 'brokerage_import_state.dart';

/// Import of brokerage notes: chooses the PDF, asks its password when needed and reviews each
/// note before it is saved.
@injectable
class BrokerageImportCubit extends Cubit<BrokerageImportState> {
  final BrokerageNoteUseCase _useCase;
  final BrokerageImportDataLoader _loader;
  final DocumentPicker _picker;
  BrokerageImportCubit( this._useCase, this._loader, this._picker ) : super(const BrokerageImportInitialState());

  /// Same key as `BrokerageNoteDataSourceImpl.passwordKey` (the app layer does not import the data layer).
  static const String passwordKey = "toast.error.brokerage_note_password";

  /// The PDF stays only in memory while it is read; the password is never kept.
  Uint8List? _bytes;
  BrokerageImportReviewState? _review;
  Map<String, String> _tickers = const {};

  /// Types chosen by the user in the note under review, by operation index. A suggested type is not
  /// here, so it follows the ticker.
  final Map<int, TypeAccountEntity> _chosenTypes = {};
  int _messageId = 0;

  @override
  void emit( BrokerageImportState state ) {
    if ( isClosed ) {
      return;
    }

    if ( state is BrokerageImportReviewState ) {
      _review = state;
    }
    super.emit(state);
  }

  Future<void> pickFile() async {
    final bytes = await _picker.pickPdf();
    if ( bytes == null ) {
      return;
    }

    _bytes = bytes;
    await _read();
  }

  Future<void> submitPassword( String password ) => _read(password: password);

  /// Goes back to the choice of the file (e.g. the password is not known).
  void restart() {
    _bytes = null;
    emit(const BrokerageImportInitialState());
  }

  Future<void> _read({ String? password }) async {
    final bytes = _bytes;
    if ( bytes == null ) {
      return;
    }

    emit(const BrokerageImportLoadingState());
    final result = await _useCase.readNotes(bytes, password: password);
    await result.fold(
      ( failure ) async {
        if ( failure.message == passwordKey ) {
          return emit(BrokerageImportPasswordState(isWrong: password != null));
        }

        _bytes = null;
        _message(failure.message);
        emit(const BrokerageImportInitialState());
      },
      ( notes ) async {
        _bytes = null;
        await _startReview(notes);
      },
    );
  }

  Future<void> _startReview( List<BrokerageNoteEntity> notes ) async {
    final data = await _loader.load();
    final failure = data.failureMessage;
    if ( failure != null ) {
      _message(failure);
      return emit(const BrokerageImportInitialState());
    }

    _tickers = await _useCase.getTickers();
    emit(_reviewOf(BrokerageImportReviewState(notes: notes, index: 0, items: const [], accounts: data.accounts, types: data.types)));
  }

  /// Review of the note of [state.index]: tickers from the note or from the memory, the existing
  /// asset of each ticker and the suggested type of the new ones. The settlement account is kept
  /// between notes of the same currency, otherwise the default account (or the only option).
  BrokerageImportReviewState _reviewOf( BrokerageImportReviewState state ) {
    _chosenTypes.clear();
    final note = state.note;
    final items = [
      for ( final operation in note.operations )
        _match(state, BrokerageImportItem(
          operation: operation,
          ticker: operation.ticker.isNotEmpty ? operation.ticker : ( _tickers[operation.security] ?? "" ),
        )),
    ];

    final options = state.settlementOptions;
    final current = state.settlementAccount;
    final settlement = ( current != null ) ? options.where((account) => account.id == current.id).firstOrNull : null;
    final account = settlement
        ?? options.where((account) => account.isDefault).firstOrNull
        ?? ( ( options.length == 1 ) ? options.first : null );

    return state.copyWith(items: items, settlementAccount: account, clearSettlementAccount: account == null, isSaving: false);
  }

  /// Existing asset of the ticker (by ticker or by name, in the currency of the note) or, for a
  /// new asset, the [chosenType] of the user or else the type suggested by the ticker.
  BrokerageImportItem _match( BrokerageImportReviewState state, BrokerageImportItem item, { TypeAccountEntity? chosenType } ) {
    final ticker = item.normalizedTicker;
    final asset = ticker.isEmpty ? null : state.accounts.where((account) {
      final isSameAsset = account.ticker == ticker || account.name.trim().toUpperCase() == ticker;
      return account.isInvestmentAccount && account.coinAcronym == state.note.coinAcronym && isSameAsset;
    }).firstOrNull;

    if ( asset != null ) {
      return BrokerageImportItem(operation: item.operation, ticker: item.ticker, asset: asset);
    }

    final suggested = BrokerageNoteCalculator.suggestType(ticker, coinAcronym: state.note.coinAcronym);
    final type = chosenType ?? state.types.where((type) => type.name == suggested).firstOrNull;
    return BrokerageImportItem(operation: item.operation, ticker: item.ticker, type: type);
  }

  void setTicker( int index, String ticker ) {
    final state = _review;
    if ( state == null ) {
      return;
    }

    final items = [...state.items];
    items[index] = _match(state, items[index].copyWith(ticker: ticker, clearAsset: true), chosenType: _chosenTypes[index]);
    emit(state.copyWith(items: items));
  }

  void selectType( int index, TypeAccountEntity type ) {
    final state = _review;
    if ( state == null ) {
      return;
    }

    _chosenTypes[index] = type;
    final items = [...state.items];
    items[index] = items[index].copyWith(type: type);
    emit(state.copyWith(items: items));
  }

  void selectSettlementAccount( AccountEntity account ) {
    final state = _review;
    if ( state != null ) {
      emit(state.copyWith(settlementAccount: account));
    }
  }

  /// Null keeps the new assets as independent accounts.
  void selectFather( AccountEntity? father ) {
    final state = _review;
    if ( state != null ) {
      emit(state.copyWith(father: father, clearFather: father == null));
    }
  }

  /// i18n key of the problem with the operation of [index], or null when it can be imported.
  String? itemError( int index ) {
    final state = _review;
    if ( state == null ) {
      return null;
    }

    return _useCase.validateItem(state.items[index], state.note.coinAcronym);
  }

  Future<void> importNote() async {
    final state = _review;
    if ( state == null || state.isSaving ) {
      return;
    }

    emit(state.copyWith(isSaving: true));
    final result = await _useCase.importNote(BrokerageImportPlan(
      note: state.note,
      items: state.items,
      settlementAccount: state.settlementAccount,
      father: state.father,
    ));

    await result.fold(
      ( failure ) async {
        _message(failure.message);
        emit(state.copyWith(isSaving: false));
      },
      ( _ ) async {
        _message("toast.success.brokerage_note_imported", isError: false);
        final imported = state.copyWith(importedCount: state.importedCount + 1);
        if ( !imported.hasNextNote ) {
          return _next(imported);
        }

        // The next note may trade an asset created now, with the balances and tickers updated.
        final data = await _loader.load(forceRefresh: true);
        _tickers = await _useCase.getTickers();
        _next(imported.copyWith(accounts: data.accounts));
      },
    );
  }

  /// Skips the note without importing it.
  void skipNote() {
    final state = _review;
    if ( state != null && !state.isSaving ) {
      _next(state);
    }
  }

  void _next( BrokerageImportReviewState state ) {
    if ( !state.hasNextNote ) {
      return emit(BrokerageImportFinishedState(state.importedCount));
    }

    // The new assets of the imported note now exist: the next note may use them.
    emit(_reviewOf(state.copyWith(index: state.index + 1)));
  }

  void _message( String message, { bool isError = true } ) {
    emit(BrokerageImportMessageState(message: message, isError: isError, id: _messageId++));
  }
}
