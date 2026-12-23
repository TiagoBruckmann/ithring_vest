import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/analysis/app/cubit/financial_strategy_cubit.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/analysis_section_card_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_preview_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_recommended_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_slider_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_tip_widget.dart';
import 'package:ithring_vest/modules/analysis/app/widgets/strategy_total_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Edits the financial strategy: the share of the revenue planned for each group (e.g. 50/30/20).
class FinancialStrategyPage extends StatelessWidget {
  const FinancialStrategyPage({ super.key });

  void _onState( BuildContext context, FinancialStrategyState state ) {
    if ( state is FinancialStrategyErrorState ) {
      return showError(state.message);
    }

    if ( state is FinancialStrategySuccessState ) {
      showSuccess(state.message);
      Session.navigation.pop();
    }
  }

  @override
  Widget build(BuildContext context) {

    return BlocProvider(
      create: ( _ ) => getIt<FinancialStrategyCubit>()..load(),
      child: BlocConsumer<FinancialStrategyCubit, FinancialStrategyState>(
        listener: _onState,
        buildWhen: ( previous, next ) => next is FinancialStrategyReadyState,
        builder: ( context, state ) {

          final cubit = BlocProvider.of<FinancialStrategyCubit>(context);
          final form = ( state is FinancialStrategyReadyState ) ? state : null;

          return VerifyConnectionWidget(
            isLoading: form == null || form.isSaving,
            keyAppBar: "pages.financial_strategy.app_bar",
            actionWidgets: [

              TextButton(
                onPressed: ( form?.canSave ?? false ) ? cubit.save : null,
                child: Text(
                  FlutterI18n.translate(context, "pages.financial_strategy.save"),
                ),
              ),

            ],
            child: ( form == null )
              ? const SizedBox.shrink()
              : _FinancialStrategyFormWidget(cubit: cubit, form: form),
          );

        },
      ),
    );
  }
}

class _FinancialStrategyFormWidget extends StatelessWidget {
  final FinancialStrategyCubit cubit;
  final FinancialStrategyReadyState form;
  const _FinancialStrategyFormWidget({ required this.cubit, required this.form });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final balance = form.balance;
    final isEnabled = !form.isSaving;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [

              Semantics(
                header: true,
                child: Text(
                  FlutterI18n.translate(context, "pages.financial_strategy.title"),
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),

              Text(
                FlutterI18n.translate(context, "pages.financial_strategy.subtitle"),
                style: theme.textTheme.bodyMedium,
              ),

            ],
          ),

          StrategyRecommendedWidget(
            isRecommended: balance.isRecommended,
            onTap: ( isEnabled ) ? cubit.useRecommended : null,
          ),

          AnalysisSectionCardWidget(
            title: "pages.financial_strategy.manual",
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [

                StrategySliderWidget(
                  group: "essential",
                  icon: Icons.restaurant_rounded,
                  color: colors.essentialExpense,
                  value: balance.essentialExpenses,
                  onChanged: ( isEnabled ) ? cubit.setEssential : null,
                ),

                StrategySliderWidget(
                  group: "non_essential",
                  icon: Icons.grid_view_rounded,
                  color: colors.nonEssentialExpense,
                  value: balance.nonEssentialExpenses,
                  onChanged: ( isEnabled ) ? cubit.setNonEssential : null,
                ),

                StrategySliderWidget(
                  group: "investments",
                  icon: Icons.trending_up_rounded,
                  color: colors.investment,
                  value: balance.investments,
                  onChanged: ( isEnabled ) ? cubit.setInvestments : null,
                ),

                const Divider(),

                StrategyTotalWidget(balance: balance),

              ],
            ),
          ),

          // The revenue of the month and the user's currency come from the stores already loaded.
          Observer(
            builder: ( _ ) => StrategyPreviewWidget(
              balance: balance,
              revenue: getIt<CategoryMobx>().revenueAmount,
              user: getIt<UserMobx>().user,
            ),
          ),

          const StrategyTipWidget(),

        ],
      ),
    );
  }
}
