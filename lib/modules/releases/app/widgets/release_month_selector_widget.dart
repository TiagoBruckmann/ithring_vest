import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// "‹ Novembro de 2026 ›": changes the budget month of the releases list. There is no month after
/// the current one, so the next button is disabled on it.
class ReleaseMonthSelectorWidget extends StatelessWidget {
  final DateTime month;
  final bool isCurrentMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  const ReleaseMonthSelectorWidget({
    super.key,
    required this.month,
    required this.isCurrentMonth,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final label = FlutterI18n.translate(
      context,
      "pages.releases.list.month",
      translationParams: {
        "month": FlutterI18n.translate(context, "shared.months.${month.month}"),
        "year": month.year.toString(),
      },
    );

    return Row(
      children: [

        IconButton(
          tooltip: FlutterI18n.translate(context, "pages.releases.list.previous_month"),
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left),
        ),

        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),

        IconButton(
          tooltip: FlutterI18n.translate(context, "pages.releases.list.next_month"),
          onPressed: ( isCurrentMonth ) ? null : onNext,
          icon: const Icon(Icons.chevron_right),
        ),

      ],
    );
  }
}
