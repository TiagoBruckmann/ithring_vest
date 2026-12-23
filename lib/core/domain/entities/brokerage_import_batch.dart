import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';

/// Everything a brokerage note writes, prepared and validated by the use case and saved in a
/// single transaction: the assets created, one investment release per operation (in the order
/// they are applied) and the note itself.
class BrokerageImportBatch extends Equatable {
  final BrokerageNoteEntity note;
  final AccountEntity settlementAccount;
  final List<AccountEntity> newAssets;
  final List<ReleaseEntity> releases;

  /// Reviewed operation of each release (same index).
  final List<BrokerageImportItem> items;

  /// Fee allocated to each release (same index), already inside its amount.
  final List<int> fees;

  const BrokerageImportBatch({
    required this.note,
    required this.settlementAccount,
    required this.newAssets,
    required this.releases,
    required this.items,
    required this.fees,
  });

  @override
  List<Object?> get props => [note, settlementAccount, newAssets, releases, items, fees];
}
