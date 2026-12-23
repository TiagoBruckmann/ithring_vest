import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// When the quotations used by the screen were taken, or that they are unavailable (then the
/// other currencies are shown apart). Shows nothing when no quotation was needed.
class QuoteStatusWidget extends StatelessWidget {
  final DateTime? updatedAt;
  final bool hasFailed;
  final TextStyle? style;
  const QuoteStatusWidget({ super.key, required this.updatedAt, required this.hasFailed, this.style });

  @override
  Widget build(BuildContext context) {

    final date = updatedAt;
    if ( date == null && !hasFailed ) {
      return const SizedBox.shrink();
    }

    final text = ( date == null )
        ? FlutterI18n.translate(context, "quotes.unavailable")
        : FlutterI18n.translate(context, "quotes.updated_at", translationParams: {
            "time": DateFormat("HH:mm").format(date.toLocal()),
          });

    return Row(
      spacing: 4,
      children: [

        Icon(
          ( date == null ) ? Icons.sync_problem_outlined : Icons.currency_exchange_outlined,
          size: 14,
          color: style?.color,
        ),

        Flexible(
          child: Text(
            text,
            style: style,
          ),
        ),

      ],
    );
  }
}
