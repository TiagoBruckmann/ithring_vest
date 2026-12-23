import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:material_ui/material_ui.dart';

/// All the recommendations of the evaluation, most relevant first.
class RecommendationsSheet extends StatelessWidget {
  final List<String> recommendations;
  const RecommendationsSheet({ super.key, required this.recommendations });

  static Future<void> show( BuildContext context, { required List<String> recommendations }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: ( _ ) => RecommendationsSheet(recommendations: recommendations),
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [

            Semantics(
              header: true,
              child: Text(
                FlutterI18n.translate(context, "pages.financial_health.tip.sheet_title"),
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 12),

            for ( final recommendation in recommendations )
              ListTile(
                contentPadding: EdgeInsets.zero,
                minTileHeight: 56,
                leading: Icon(Icons.lightbulb_outline_rounded, color: theme.primaryColor),
                title: Text(FlutterI18n.translate(context, "pages.financial_health.recommendation.$recommendation")),
              ),

          ],
        ),
      ),
    );
  }
}
