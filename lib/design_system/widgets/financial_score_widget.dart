import 'dart:async';

import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/routes/paths/financial_health_path.dart';
import 'package:ithring_vest/design_system/style/financial_health_style.dart';
import 'package:ithring_vest/design_system/widgets/circular_progress_painter_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Summary of the financial health (dashboard, analysis and categories). Opens the financial
/// health screen.
class FinancialScoreWidget extends StatelessWidget {
  final bool showSeeDetailsBtn;
  const FinancialScoreWidget({ super.key, this.showSeeDetailsBtn = false });

  void _openDetails() {
    unawaited(Session.navigation.push(FinancialHealthPath().financialHealth));
  }

  @override
  Widget build(BuildContext context) {

    final healthMobx = getIt<FinancialHealthMobx>();
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _openDetails,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.primaryColor,
            ),
          ),
          child: Observer(
            builder: ( context ) {

              final evaluation = healthMobx.evaluation;
              if ( evaluation == null ) {
                return ( healthMobx.loadResult is StoreFailure )
                  ? const _ScoreErrorWidget()
                  : const SizedBox(
                      height: 150,
                      child: Center(child: CircularProgressIndicator()),
                    );
              }

              return _ScoreContentWidget(
                evaluation: evaluation,
                showSeeDetailsBtn: showSeeDetailsBtn,
                onDetails: _openDetails,
              );

            },
          ),
        ),
      ),
    );
  }
}

class _ScoreContentWidget extends StatelessWidget {
  final FinancialHealthEvaluationEntity evaluation;
  final bool showSeeDetailsBtn;
  final VoidCallback onDetails;
  const _ScoreContentWidget({ required this.evaluation, required this.showSeeDetailsBtn, required this.onDetails });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final score = evaluation.score;
    final level = evaluation.level;
    final color = FinancialHealthStyle.levelColor(context, level, fallback: theme.colorScheme.onSurfaceVariant);
    final levelKey = level?.key ?? "pending";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [

            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  FlutterI18n.translate(context, "pages.financial_score.title"),
                  style: theme.textTheme.titleMedium?.apply(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ),

            Icon(
              Icons.chevron_right,
              color: theme.colorScheme.onSurface,
              size: 22,
            ),

          ],
        ),

        const SizedBox(height: 20),

        Row(
          children: [

            Semantics(
              label: ( score == null )
                ? FlutterI18n.translate(context, "pages.financial_health.no_score")
                : FlutterI18n.translate(context, "pages.financial_health.score_semantics", translationParams: { "score": "$score" }),
              child: ExcludeSemantics(
                child: SizedBox(
                  width: 110,
                  height: 110,
                  child: CustomPaint(
                    painter: CircularProgressPainterWidget(
                      progress: ( score ?? 0 ) / 100,
                      primaryColor: color,
                      backgroundColor: theme.snackBarTheme.backgroundColor ?? theme.colorScheme.surface,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [

                          Text(
                            ( score == null ) ? "—" : "$score",
                            style: theme.textTheme.headlineMedium,
                          ),

                          const SizedBox(height: 2),

                          Text(
                            "/100",
                            style: theme.textTheme.titleMedium?.apply(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),

                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 20),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [

                  Text(
                    FlutterI18n.translate(context, "pages.financial_health.level.$levelKey.title"),
                    style: theme.textTheme.titleMedium?.apply(
                      color: color,
                    ),
                  ),

                  Text(
                    FlutterI18n.translate(context, "pages.financial_health.level.$levelKey.subtitle"),
                    style: theme.textTheme.titleSmall,
                  ),

                  if ( !evaluation.isComplete && score != null )
                    Text(
                      FlutterI18n.translate(context, "pages.financial_health.partial_short"),
                      style: theme.textTheme.bodySmall,
                    ),

                  if ( showSeeDetailsBtn )
                    Padding(
                      padding: const EdgeInsets.only( top: 4 ),
                      child: OutlinedButton(
                        onPressed: onDetails,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          side: BorderSide(
                            color: theme.primaryColor,
                            width: 0.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          minimumSize: const Size(48, 48),
                        ),
                        child: Text(
                          FlutterI18n.translate(context, "pages.financial_score.btn_details"),
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ),

                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The data of the score could not be loaded: offers a retry.
class _ScoreErrorWidget extends StatelessWidget {
  const _ScoreErrorWidget();

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return SizedBox(
      height: 150,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [

            Text(
              FlutterI18n.translate(context, "pages.financial_health.load_error"),
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),

            TextButton(
              onPressed: () => unawaited(getIt<UserMobx>().loadUserData(forceRefresh: true)),
              child: Text(
                FlutterI18n.translate(context, "shared.try_again"),
              ),
            ),

          ],
        ),
      ),
    );
  }
}
