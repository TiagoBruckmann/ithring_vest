import 'dart:async';

import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/goal_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/goals/goal_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_input_builder.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/design_system/widgets/default_icon_button.dart';
import 'package:ithring_vest/modules/categories/app/widgets/goal_card_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// "Objetivos" tab of the planning screen: the financial goals of the user, with the progress of
/// each one (the value of the linked account).
class GoalsTabWidget extends StatelessWidget {
  const GoalsTabWidget({ super.key });

  void _openForm( { Object? goal } ) {
    unawaited(Session.navigation.push(CategoriesPath().goalForm, object: goal));
  }

  @override
  Widget build(BuildContext context) {

    final goalMobx = getIt<GoalMobx>();
    final accountMobx = getIt<AccountMobx>();
    final quoteMobx = getIt<QuoteMobx>();

    return RefreshIndicator(
      onRefresh: () => goalMobx.getGoals(forceRefresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            DefaultIconButton(
              function: _openForm,
              text: "pages.goals.btn_create",
            ),

            const SizedBox(height: 12),

            // Every observable is read here, inside the builder: reads made in the build of a
            // child widget are not tracked, and the list would not refresh after a new goal.
            Observer(
              builder: ( context ) => _GoalsContentWidget(
                isLoaded: goalMobx.isLoaded,
                hasError: goalMobx.loadResult is StoreFailure,
                goals: goalMobx.goals.toList(),
                accounts: accountMobx.allAccounts,
                quotes: quoteMobx.snapshot,
                onRetry: () => unawaited(goalMobx.getGoals(forceRefresh: true)),
                onOpen: ( goal ) => _openForm(goal: goal),
              ),
            ),

          ],
        ),
      ),
    );
  }
}

class _GoalsContentWidget extends StatelessWidget {
  final bool isLoaded;
  final bool hasError;
  final List<GoalEntity> goals;
  final List<AccountEntity> accounts;
  final QuoteSnapshot quotes;
  final VoidCallback onRetry;
  final ValueChanged<GoalEntity> onOpen;
  const _GoalsContentWidget({
    required this.isLoaded,
    required this.hasError,
    required this.goals,
    required this.accounts,
    required this.quotes,
    required this.onRetry,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    if ( !isLoaded ) {
      if ( hasError ) {
        return Padding(
          padding: const EdgeInsets.symmetric( vertical: 24 ),
          child: Column(
            spacing: 8,
            children: [

              Text(
                FlutterI18n.translate(context, "pages.goals.load_error"),
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),

              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(FlutterI18n.translate(context, "shared.try_again")),
              ),

            ],
          ),
        );
      }

      return const Padding(
        padding: EdgeInsets.symmetric( vertical: 24 ),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if ( goals.isEmpty ) {
      return Padding(
        padding: const EdgeInsets.symmetric( vertical: 24 ),
        child: Column(
          spacing: 12,
          children: [

            Icon(Icons.flag_outlined, size: 48, color: theme.colorScheme.onSurfaceVariant),

            Text(
              FlutterI18n.translate(context, "pages.goals.empty"),
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),

          ],
        ),
      );
    }

    return Column(
      children: [

        for ( final goal in goals )
          _GoalItemWidget(
            key: ValueKey(goal.id),
            goal: goal,
            accounts: accounts,
            quotes: quotes,
            onTap: () => onOpen(goal),
          ),

      ],
    );
  }
}

class _GoalItemWidget extends StatelessWidget {
  final GoalEntity goal;
  final List<AccountEntity> accounts;
  final QuoteSnapshot quotes;
  final VoidCallback onTap;
  const _GoalItemWidget({ super.key, required this.goal, required this.accounts, required this.quotes, required this.onTap });

  @override
  Widget build(BuildContext context) {

    final account = accounts.where((item) => item.id == goal.accountId).firstOrNull;
    final accumulated = FinancialHealthInputBuilder.goalAccumulated(goal, accounts, quotes: quotes);

    return GoalCardWidget(
      goal: goal,
      accountName: account?.name ?? FlutterI18n.translate(context, "pages.goals.inactive_account"),
      accumulated: accumulated,
      progress: ( accumulated == null ) ? 0 : FinancialHealthInputBuilder.goalProgress(goal, accumulated),
      onTap: onTap,
    );
  }
}
