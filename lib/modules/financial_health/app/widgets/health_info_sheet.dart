import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_matrix.dart';
import 'package:material_ui/material_ui.dart';

/// How the score is calculated: the pillars and their weights, the levels and the rule for
/// missing data.
class HealthInfoSheet extends StatelessWidget {
  const HealthInfoSheet({ super.key });

  static Future<void> show( BuildContext context ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: ( _ ) => const HealthInfoSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [

            Semantics(
              header: true,
              child: Text(
                FlutterI18n.translate(context, "pages.financial_health.info.title"),
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 12),

            Text(
              FlutterI18n.translate(context, "pages.financial_health.info.body"),
              style: theme.textTheme.bodyMedium,
            ),

            const SizedBox(height: 12),

            for ( final pillar in FinancialHealthPillarEnum.values )
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(FlutterI18n.translate(context, "pages.financial_health.pillar.${pillar.key}.title")),
                trailing: Text(
                  "${FinancialHealthMatrix.pillarWeights[pillar] ?? 0}%",
                  style: theme.textTheme.titleSmall,
                ),
              ),

            const SizedBox(height: 8),

            Text(
              FlutterI18n.translate(context, "pages.financial_health.info.levels"),
              style: theme.textTheme.bodyMedium,
            ),

            const SizedBox(height: 8),

            Text(
              FlutterI18n.translate(context, "pages.financial_health.info.missing_data"),
              style: theme.textTheme.bodyMedium,
            ),

            const SizedBox(height: 8),

            Text(
              FlutterI18n.translate(
                context,
                "pages.financial_health.info.version",
                translationParams: { "version": "${FinancialHealthMatrix.version}" },
              ),
              style: theme.textTheme.bodySmall,
            ),

          ],
        ),
      ),
    );
  }
}
