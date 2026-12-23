import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_cubit.dart';
import 'package:ithring_vest/modules/releases/app/widgets/brokerage_note_summary_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/brokerage_operation_tile_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_option.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_options_sheet.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_selector_tile_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Review of a brokerage note: totals, settlement account, father of the new assets and the
/// operations (ticker and type of each one) before it is imported.
class BrokerageNoteReviewWidget extends StatelessWidget {
  final BrokerageImportCubit cubit;
  final BrokerageImportReviewState state;
  const BrokerageNoteReviewWidget({ super.key, required this.cubit, required this.state });

  /// Currency used to show the values of the note: the settlement account, or another account in
  /// the same currency; without one, the ISO code with the separators of the user's currency.
  CoinEntity _coin() {
    final acronym = state.note.coinAcronym;
    final account = state.settlementAccount ?? state.accounts.where((account) => account.coinAcronym == acronym).firstOrNull;
    final user = Session.user;
    return CoinEntity(
      name: "coins.$acronym",
      acronym: acronym,
      symbol: account?.coinSymbol ?? acronym,
      thousandSeparator: account?.thousandSeparator ?? user.thousandSeparator,
      decimalSeparator: account?.decimalSeparator ?? user.decimalSeparator,
      decimalPlaces: account?.decimalPlaces ?? 2,
    );
  }

  ReleaseOption<AccountEntity> _accountOption( BuildContext context, AccountEntity account ) {
    return ReleaseOption(
      value: account,
      title: account.name,
      subtitle: "${FlutterI18n.translate(context, "pages.releases.current_balance")}: ${account.amount}",
      leading: AppIconWidget(icon: account.icon),
    );
  }

  Future<void> _chooseSettlement( BuildContext context ) async {
    final account = await ReleaseOptionsSheet.show<AccountEntity>(
      context,
      title: "pages.brokerage_import.review.settlement_account",
      options: [ for ( final account in state.settlementOptions ) _accountOption(context, account) ],
      selected: state.settlementAccount,
    );

    if ( account != null ) {
      cubit.selectSettlementAccount(account);
    }
  }

  Future<void> _chooseFather( BuildContext context ) async {
    // The empty account is the "none - independent account" option (null is a dismissed sheet).
    const none = AccountEntity.empty();
    final father = await ReleaseOptionsSheet.show<AccountEntity>(
      context,
      title: "pages.brokerage_import.review.father",
      options: [
        ReleaseOption(
          value: none,
          title: FlutterI18n.translate(context, "fields.father_account.hint"),
          subtitle: FlutterI18n.translate(context, "pages.brokerage_import.review.father_none"),
          leading: const Icon(Icons.account_tree_outlined),
        ),
        for ( final account in state.fatherOptions ) _accountOption(context, account),
      ],
      selected: state.father ?? none,
    );

    if ( father != null ) {
      cubit.selectFather(( father.id.isEmpty ) ? null : father);
    }
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final note = state.note;
    final coin = _coin();
    final fees = state.fees;
    final settlement = state.settlementAccount;
    final father = state.father;
    final hasNewAssets = state.items.any((item) => item.isNewAsset);
    final canImport = !note.hasUnsupportedOperations && note.isBalanced && settlement != null && !state.isSaving;

    return ListView(
      key: PageStorageKey("brokerage_note_${state.index}"),
      children: [

        if ( state.notes.length > 1 )
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              FlutterI18n.translate(context, "pages.brokerage_import.review.note_count", translationParams: {
                "current": "${state.index + 1}",
                "total": "${state.notes.length}",
              }),
              style: theme.textTheme.labelLarge,
            ),
          ),

        BrokerageNoteSummaryWidget(note: note, coin: coin),

        _SectionTitle( text: "pages.brokerage_import.review.settlement_account" ),

        ReleaseSelectorTileWidget(
          leading: AppIconWidget(icon: settlement?.icon),
          title: settlement?.name,
          subtitle: "pages.releases.current_balance",
          amount: settlement?.amount ?? "",
          emptyText: ( state.settlementOptions.isEmpty ) ? "pages.brokerage_import.review.no_settlement_account" : "pages.brokerage_import.review.choose_settlement_account",
          onTap: ( state.settlementOptions.isEmpty ) ? null : () => _chooseSettlement(context),
        ),

        if ( hasNewAssets ) ...[

          _SectionTitle( text: "pages.brokerage_import.review.father" ),

          ReleaseSelectorTileWidget(
            leading: ( father == null ) ? const Icon(Icons.account_tree_outlined) : AppIconWidget(icon: father.icon),
            title: father?.name ?? FlutterI18n.translate(context, "fields.father_account.hint"),
            subtitle: ( father == null ) ? "pages.brokerage_import.review.father_none" : "pages.releases.current_balance",
            amount: father?.amount ?? "",
            emptyText: "fields.father_account.hint",
            onTap: () => _chooseFather(context),
          ),

        ],

        _SectionTitle( text: "pages.brokerage_import.review.operations" ),

        for ( var i = 0; i < state.items.length; i++ )
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BrokerageOperationTileWidget(
              key: ValueKey("brokerage_operation_${state.index}_$i"),
              item: state.items[i],
              fee: fees[i],
              coin: coin,
              types: state.types,
              error: cubit.itemError(i),
              onTickerChanged: ( ticker ) => cubit.setTicker(i, ticker),
              onTypeSelected: ( type ) => cubit.selectType(i, type),
            ),
          ),

        const SizedBox(height: 16),

        FilledButton(
          onPressed: canImport ? cubit.importNote : null,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: Text(FlutterI18n.translate(context, "pages.brokerage_import.review.import")),
        ),

        if ( state.notes.length > 1 ) ...[

          const SizedBox(height: 8),

          TextButton(
            onPressed: state.isSaving ? null : cubit.skipNote,
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: Text(FlutterI18n.translate(context, "pages.brokerage_import.review.skip")),
          ),

        ],

        const SizedBox(height: 16),

      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle({ required this.text });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        FlutterI18n.translate(context, text),
        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}
