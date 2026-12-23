part of 'brokerage_import_cubit.dart';

abstract class BrokerageImportState extends Equatable {
  const BrokerageImportState();

  @override
  List<Object?> get props => [];
}

/// Waiting for the user to choose the PDF.
class BrokerageImportInitialState extends BrokerageImportState {
  const BrokerageImportInitialState();
}

class BrokerageImportLoadingState extends BrokerageImportState {
  const BrokerageImportLoadingState();
}

/// The PDF is protected: asks the password ([isWrong] after a wrong one).
class BrokerageImportPasswordState extends BrokerageImportState {
  final bool isWrong;
  const BrokerageImportPasswordState({ this.isWrong = false });

  @override
  List<Object?> get props => [isWrong];
}

/// Review of the note [index] of [notes] before it is imported.
class BrokerageImportReviewState extends BrokerageImportState {
  final List<BrokerageNoteEntity> notes;
  final int index;
  final List<BrokerageImportItem> items;

  /// Active accounts of the user (flattened: fathers, children and assets).
  final List<AccountEntity> accounts;

  /// Account types that an imported asset can have (investment, not crypto).
  final List<TypeAccountEntity> types;
  final AccountEntity? settlementAccount;
  final AccountEntity? father;
  final bool isSaving;
  final int importedCount;

  const BrokerageImportReviewState({
    required this.notes,
    required this.index,
    required this.items,
    required this.accounts,
    required this.types,
    this.settlementAccount,
    this.father,
    this.isSaving = false,
    this.importedCount = 0,
  });

  BrokerageNoteEntity get note => notes[index];

  bool get hasNextNote => index + 1 < notes.length;

  /// Common active accounts in the currency of the note.
  List<AccountEntity> get settlementOptions => accounts
      .where((account) => !account.isInvestmentAccount && account.coinAcronym == note.coinAcronym)
      .toList();

  /// Only independent accounts can be the father of the new assets.
  List<AccountEntity> get fatherOptions => accounts
      .where((account) => !account.isChild && !account.isInvestmentAccount)
      .toList();

  /// Fee of each operation (same index as [items]).
  List<int> get fees => BrokerageNoteCalculator.allocateFees(note.operations, note.feesAmount);

  BrokerageImportReviewState copyWith({
    int? index,
    List<BrokerageImportItem>? items,
    List<AccountEntity>? accounts,
    AccountEntity? settlementAccount,
    AccountEntity? father,
    bool clearSettlementAccount = false,
    bool clearFather = false,
    bool? isSaving,
    int? importedCount,
  }) {
    return BrokerageImportReviewState(
      notes: notes,
      index: index ?? this.index,
      items: items ?? this.items,
      accounts: accounts ?? this.accounts,
      types: types,
      settlementAccount: clearSettlementAccount ? null : ( settlementAccount ?? this.settlementAccount ),
      father: clearFather ? null : ( father ?? this.father ),
      isSaving: isSaving ?? this.isSaving,
      importedCount: importedCount ?? this.importedCount,
    );
  }

  @override
  List<Object?> get props => [notes, index, items, accounts, types, settlementAccount, father, isSaving, importedCount];
}

/// One-off message (toast); [id] makes two equal messages distinct.
class BrokerageImportMessageState extends BrokerageImportState {
  final String message;
  final bool isError;
  final int id;
  const BrokerageImportMessageState({ required this.message, required this.id, this.isError = true });

  @override
  List<Object?> get props => [message, isError, id];
}

/// Every note was reviewed: [importedCount] of them were imported.
class BrokerageImportFinishedState extends BrokerageImportState {
  final int importedCount;
  const BrokerageImportFinishedState( this.importedCount );

  @override
  List<Object?> get props => [importedCount];
}
