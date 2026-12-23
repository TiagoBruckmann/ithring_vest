import 'package:equatable/equatable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';

/// What the user confirmed in the review of a note: the account that settles it, the father of
/// the new assets (null = independent accounts) and the reviewed operations, in the note order.
class BrokerageImportPlan extends Equatable {
  final BrokerageNoteEntity note;
  final AccountEntity? settlementAccount;
  final AccountEntity? father;
  final List<BrokerageImportItem> items;

  const BrokerageImportPlan({ required this.note, required this.items, this.settlementAccount, this.father });

  @override
  List<Object?> get props => [note, settlementAccount, father, items];
}
