import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:intl/intl.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Header of the review: broker, number, trading day, totals of the note and a warning when the
/// note cannot be imported (operations of other markets or totals that do not add up).
class BrokerageNoteSummaryWidget extends StatelessWidget {
  final BrokerageNoteEntity note;
  final CoinEntity coin;
  const BrokerageNoteSummaryWidget({ super.key, required this.note, required this.coin });

  String _money( int value ) {
    return Session.coinFormatter.intToCoin(
      value,
      leftSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
      decimalPlaces: coin.decimalPlaces,
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final operations = note.operations.fold(0, (total, operation) => total + operation.signedAmount);
    final netKey = ( note.netAmount < 0 ) ? "net_debit" : "net_credit";
    final warning = note.hasUnsupportedOperations
        ? "pages.brokerage_import.review.unsupported_warning"
        : ( note.isBalanced ? null : "pages.brokerage_import.review.unbalanced_warning" );

    final rows = <(String, String)>[
      ("pages.brokerage_import.review.operations_total", _money(operations.abs())),
      ("pages.brokerage_import.review.fees", _money(note.feesAmount)),
      if ( note.irrfAmount != 0 )
        ("pages.brokerage_import.review.irrf", _money(note.irrfAmount)),
      ("pages.brokerage_import.review.$netKey", _money(note.netAmount.abs())),
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [

            Text(
              note.brokerName,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),

            Text(
              [
                if ( note.number.isNotEmpty )
                  FlutterI18n.translate(context, "pages.brokerage_import.review.number", translationParams: {"number": note.number}),
                DateFormat("dd/MM/yyyy").format(note.tradeDate),
                note.coinAcronym,
              ].join(" · "),
              style: theme.textTheme.bodySmall,
            ),

            const SizedBox(height: 8),

            for ( final ( label, value ) in rows )
              Semantics(
                label: "${FlutterI18n.translate(context, label)}: $value",
                excludeSemantics: true,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(FlutterI18n.translate(context, label), style: theme.textTheme.bodyMedium),
                    ),
                    Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),

            if ( warning != null ) ...[

              const SizedBox(height: 8),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Icon(Icons.warning_amber_rounded, color: semantic.healthBad),
                  Expanded(
                    child: Text(
                      FlutterI18n.translate(context, warning),
                      style: theme.textTheme.bodySmall?.copyWith(color: semantic.healthBad),
                    ),
                  ),
                ],
              ),

            ],

          ],
        ),
      ),
    );
  }
}
