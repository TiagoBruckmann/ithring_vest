import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_section_card_widget.dart';
import 'package:material_ui/material_ui.dart';

/// "Dica do IthringVest": the most relevant recommendation, with access to all of them. Without
/// any recommendation backed by data, shows a general tip and no button.
class HealthTipCardWidget extends StatelessWidget {
  final List<String> recommendations;
  final VoidCallback onSeeAll;
  const HealthTipCardWidget({ super.key, required this.recommendations, required this.onSeeAll });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final tip = recommendations.isEmpty ? null : recommendations.first;

    return HealthSectionCardWidget(
      title: "pages.financial_health.tip.title",
      borderColor: theme.primaryColor,
      leading: Icon(Icons.lightbulb_outline_rounded, color: theme.primaryColor),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [

          Text(
            FlutterI18n.translate(context, ( tip == null ) ? "pages.financial_health.tip.general" : "pages.financial_health.recommendation.$tip"),
            style: theme.textTheme.bodyMedium,
          ),

          if ( tip != null )
            OutlinedButton(
              onPressed: onSeeAll,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                side: BorderSide(color: theme.primaryColor),
              ),
              child: Text(
                FlutterI18n.translate(context, "pages.financial_health.tip.see_all"),
              ),
            ),

        ],
      ),
    );
  }
}
