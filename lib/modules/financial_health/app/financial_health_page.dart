import 'dart:async';

import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_evaluation_entity.dart';
import 'package:ithring_vest/core/domain/entities/financial_health_record_entity.dart';
import 'package:ithring_vest/core/domain/entities/pillar_result_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_highlights_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_info_sheet.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_progress_chart_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_score_header_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/health_tip_card_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/pillar_card_widget.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/pillar_detail_sheet.dart';
import 'package:ithring_vest/modules/financial_health/app/widgets/recommendations_sheet.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Financial health of the user (docs/financial-health-engine.md): overall score, the five
/// pillars, tips, highlights and the progress of the last months. Every value comes from the
/// domain (`FinancialHealthMobx`); this screen only shows it.
class FinancialHealthPage extends StatelessWidget {
  const FinancialHealthPage({ super.key });

  Future<void> _refresh() => getIt<UserMobx>().loadUserData(forceRefresh: true);

  @override
  Widget build(BuildContext context) {

    final healthMobx = getIt<FinancialHealthMobx>();

    return VerifyConnectionWidget(
      keyAppBar: "pages.financial_health.app_bar",
      actionWidgets: [

        IconButton(
          tooltip: FlutterI18n.translate(context, "pages.financial_health.info.title"),
          onPressed: () => unawaited(HealthInfoSheet.show(context)),
          icon: const Icon(Icons.info_outline),
        ),

      ],
      child: Observer(
        builder: ( context ) {

          final evaluation = healthMobx.evaluation;
          if ( evaluation != null ) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: _FinancialHealthContentWidget(evaluation: evaluation, progress: healthMobx.progress),
            );
          }

          if ( healthMobx.loadResult is StoreFailure ) {
            return _FinancialHealthErrorWidget(onRetry: () => unawaited(_refresh()));
          }

          return const Center(child: CircularProgressIndicator());

        },
      ),
    );
  }
}

class _FinancialHealthContentWidget extends StatelessWidget {
  final FinancialHealthEvaluationEntity evaluation;
  final List<FinancialHealthRecordEntity> progress;
  const _FinancialHealthContentWidget({ required this.evaluation, required this.progress });

  void _openPillar( BuildContext context, PillarResultEntity pillar ) {
    unawaited(PillarDetailSheet.show(
      context,
      pillar: pillar,
      // "Planejamento" is a bottom bar tab: it is opened with go, on the goals tab.
      onManageGoals: () => Session.navigation.go(CategoriesPath().goals),
    ));
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [

        HealthScoreHeaderWidget(evaluation: evaluation),

        const SizedBox(height: 24),

        Semantics(
          header: true,
          child: Text(
            FlutterI18n.translate(context, "pages.financial_health.pillars.title"),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),

        Text(
          FlutterI18n.translate(context, "pages.financial_health.pillars.subtitle"),
          style: theme.textTheme.bodySmall,
        ),

        const SizedBox(height: 12),

        _TwoColumnsWidget(
          children: [

            for ( final pillar in evaluation.pillars )
              PillarCardWidget(
                key: ValueKey(pillar.pillar),
                pillar: pillar,
                onTap: () => _openPillar(context, pillar),
              ),

            HealthTipCardWidget(
              recommendations: evaluation.recommendations,
              onSeeAll: () => unawaited(RecommendationsSheet.show(context, recommendations: evaluation.recommendations)),
            ),

          ],
        ),

        const SizedBox(height: 24),

        Semantics(
          header: true,
          child: Text(
            FlutterI18n.translate(context, "pages.financial_health.highlights.title"),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),

        const SizedBox(height: 12),

        HealthHighlightsWidget(
          strengths: evaluation.strengths,
          improvements: evaluation.improvements,
        ),

        const SizedBox(height: 24),

        HealthProgressChartWidget(records: progress),

        const SizedBox(height: 24),

      ],
    );
  }
}

/// Two cards per row on wide screens; one per row on narrow screens or with a large font.
class _TwoColumnsWidget extends StatelessWidget {
  final List<Widget> children;
  const _TwoColumnsWidget({ required this.children });

  static const double _spacing = 12;

  @override
  Widget build(BuildContext context) {

    return LayoutBuilder(
      builder: ( context, constraints ) {

        final isSingle = constraints.maxWidth < 520 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
        final width = isSingle ? constraints.maxWidth : ( constraints.maxWidth - _spacing ) / 2;

        return Wrap(
          spacing: _spacing,
          runSpacing: _spacing,
          children: [
            for ( final child in children )
              SizedBox(width: width, child: child),
          ],
        );

      },
    );
  }
}

class _FinancialHealthErrorWidget extends StatelessWidget {
  final VoidCallback onRetry;
  const _FinancialHealthErrorWidget({ required this.onRetry });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [

          Text(
            FlutterI18n.translate(context, "pages.financial_health.load_error"),
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),

          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(FlutterI18n.translate(context, "shared.try_again")),
          ),

        ],
      ),
    );
  }
}
