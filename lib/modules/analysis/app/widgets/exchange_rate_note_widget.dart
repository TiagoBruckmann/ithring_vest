import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:intl/intl.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/design_system/formatters/quote_formatter.dart';
import 'package:material_ui/material_ui.dart';

/// Which quotation converted the categories in other currencies of the month: the current one
/// for the current month, the closing rate of the month for the past ones. Also says when some
/// currency could not be converted. Shows nothing when the month has only the user's currency.
class ExchangeRateNoteWidget extends StatelessWidget {
  final MonthlySummaryEntity summary;
  final UserEntity user;
  final bool isCurrentMonth;
  const ExchangeRateNoteWidget({ super.key, required this.summary, required this.user, required this.isCurrentMonth });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final rates = summary.exchangeRates;
    if ( rates.isEmpty && !summary.isPartial ) {
      return const SizedBox.shrink();
    }

    final labels = rates.map((rate) => QuoteFormatter.rateLabel(
      rate,
      leftSymbol: user.coinSymbol,
      thousandSeparator: user.thousandSeparator,
      decimalSeparator: user.decimalSeparator,
      decimalPlaces: user.decimalPlaces,
    )).join(" · ");

    return Padding(
      padding: const EdgeInsets.only( top: 12 ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [

          if ( rates.isNotEmpty )
            Text(
              ( isCurrentMonth )
                ? FlutterI18n.translate(context, "quotes.current", translationParams: { "rates": labels })
                : FlutterI18n.translate(context, "quotes.closing", translationParams: {
                    "date": DateFormat("dd/MM").format(rates.first.quotedAt),
                    "rates": labels,
                  }),
              style: theme.textTheme.bodySmall,
            ),

          if ( summary.isPartial )
            Text(
              FlutterI18n.translate(context, "quotes.partial"),
              style: theme.textTheme.bodySmall,
            ),

        ],
      ),
    );
  }
}
