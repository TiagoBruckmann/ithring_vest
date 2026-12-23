import 'package:ithring_vest/core/domain/enums/financial_health_level_enum.dart';
import 'package:ithring_vest/core/domain/enums/financial_health_pillar_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Colors and icons of the financial health (levels and pillars), shared by the dashboard card
/// and the financial health screens.
abstract final class FinancialHealthStyle {

  /// Color of a level; null (no score yet) uses the neutral [fallback].
  static Color levelColor( BuildContext context, FinancialHealthLevelEnum? level, { required Color fallback }) {
    final colors = AppSemanticColors.of(context);
    return switch ( level ) {
      FinancialHealthLevelEnum.veryGood || FinancialHealthLevelEnum.good => colors.healthGood,
      FinancialHealthLevelEnum.average => colors.healthAverage,
      FinancialHealthLevelEnum.bad => colors.healthBad,
      null => fallback,
    };
  }

  static Color pillarColor( BuildContext context, FinancialHealthPillarEnum pillar ) {
    final colors = AppSemanticColors.of(context);
    return switch ( pillar ) {
      FinancialHealthPillarEnum.security => colors.pillarSecurity,
      FinancialHealthPillarEnum.control => colors.pillarControl,
      FinancialHealthPillarEnum.credit => colors.pillarCredit,
      FinancialHealthPillarEnum.wealth => colors.pillarWealth,
      FinancialHealthPillarEnum.planning => colors.pillarPlanning,
    };
  }

  static IconData pillarIcon( FinancialHealthPillarEnum pillar ) {
    return switch ( pillar ) {
      FinancialHealthPillarEnum.security => Icons.shield_rounded,
      FinancialHealthPillarEnum.control => Icons.account_balance_wallet_rounded,
      FinancialHealthPillarEnum.credit => Icons.credit_card_rounded,
      FinancialHealthPillarEnum.wealth => Icons.trending_up_rounded,
      FinancialHealthPillarEnum.planning => Icons.track_changes_rounded,
    };
  }
}
