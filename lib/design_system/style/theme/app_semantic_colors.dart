import 'package:ithring_vest/design_system/style/theme/app_colors_dark.dart';
import 'package:ithring_vest/design_system/style/theme/app_colors_light.dart';
import 'package:material_ui/material_ui.dart';

/// Product colors that have no slot in [ColorScheme] (category and release kinds, subtle borders,
/// financial health pillars and levels).
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  final Color revenue;
  final Color essentialExpense;
  final Color nonEssentialExpense;
  final Color subtleBorder;

  /// Expense release (the revenue release uses [revenue]).
  final Color expense;

  /// Investment release and the investments group of the analysis.
  final Color investment;

  /// Transfer release.
  final Color transfer;

  /// Financial health pillars: security, control, credit, wealth building and planning.
  final Color pillarSecurity;
  final Color pillarControl;
  final Color pillarCredit;
  final Color pillarWealth;
  final Color pillarPlanning;

  /// Financial health levels: good / very good, average and bad.
  final Color healthGood;
  final Color healthAverage;
  final Color healthBad;

  const AppSemanticColors({
    required this.revenue,
    required this.essentialExpense,
    required this.nonEssentialExpense,
    required this.subtleBorder,
    required this.expense,
    required this.transfer,
    required this.investment,
    required this.pillarSecurity,
    required this.pillarControl,
    required this.pillarCredit,
    required this.pillarWealth,
    required this.pillarPlanning,
    required this.healthGood,
    required this.healthAverage,
    required this.healthBad,
  });

  static const dark = AppSemanticColors(
    revenue: AppColorsDark.primaryGreen,
    essentialExpense: AppColorsDark.primaryBlue,
    nonEssentialExpense: AppColorsDark.neonPurple,
    subtleBorder: AppColorsDark.elevatedCardBackground,
    expense: AppColorsDark.expenses,
    transfer: AppColorsDark.primaryBlue,
    investment: AppColorsDark.investment,
    pillarSecurity: AppColorsDark.primaryGreen,
    pillarControl: AppColorsDark.primaryBlue,
    pillarCredit: AppColorsDark.middleUse,
    pillarWealth: AppColorsDark.neonPurple,
    pillarPlanning: AppColorsDark.cyan,
    healthGood: AppColorsDark.primaryGreen,
    healthAverage: AppColorsDark.warning,
    healthBad: AppColorsDark.expenses,
  );

  static const light = AppSemanticColors(
    revenue: AppColorsLight.primaryGreen,
    essentialExpense: AppColorsLight.primaryBlue,
    nonEssentialExpense: AppColorsLight.primaryPurple,
    subtleBorder: AppColorsLight.neonBlue,
    expense: AppColorsLight.expenses,
    transfer: AppColorsLight.darkBlue,
    investment: AppColorsLight.investment,
    pillarSecurity: AppColorsLight.darkGreen,
    pillarControl: AppColorsLight.darkBlue,
    pillarCredit: AppColorsLight.investment,
    pillarWealth: AppColorsLight.darkPurple,
    pillarPlanning: AppColorsLight.cyan,
    healthGood: AppColorsLight.darkGreen,
    healthAverage: AppColorsLight.investment,
    healthBad: AppColorsLight.expenses,
  );

  static AppSemanticColors of( BuildContext context ) {
    final theme = Theme.of(context);
    return theme.extension<AppSemanticColors>() ?? ( theme.brightness == Brightness.dark ? dark : light );
  }

  @override
  AppSemanticColors copyWith({
    Color? revenue,
    Color? essentialExpense,
    Color? nonEssentialExpense,
    Color? subtleBorder,
    Color? expense,
    Color? transfer,
    Color? investment,
    Color? pillarSecurity,
    Color? pillarControl,
    Color? pillarCredit,
    Color? pillarWealth,
    Color? pillarPlanning,
    Color? healthGood,
    Color? healthAverage,
    Color? healthBad,
  }) {
    return AppSemanticColors(
      revenue: revenue ?? this.revenue,
      essentialExpense: essentialExpense ?? this.essentialExpense,
      nonEssentialExpense: nonEssentialExpense ?? this.nonEssentialExpense,
      subtleBorder: subtleBorder ?? this.subtleBorder,
      expense: expense ?? this.expense,
      transfer: transfer ?? this.transfer,
      investment: investment ?? this.investment,
      pillarSecurity: pillarSecurity ?? this.pillarSecurity,
      pillarControl: pillarControl ?? this.pillarControl,
      pillarCredit: pillarCredit ?? this.pillarCredit,
      pillarWealth: pillarWealth ?? this.pillarWealth,
      pillarPlanning: pillarPlanning ?? this.pillarPlanning,
      healthGood: healthGood ?? this.healthGood,
      healthAverage: healthAverage ?? this.healthAverage,
      healthBad: healthBad ?? this.healthBad,
    );
  }

  @override
  AppSemanticColors lerp( ThemeExtension<AppSemanticColors>? other, double t ) {
    if ( other is! AppSemanticColors ) {
      return this;
    }

    Color mix( Color a, Color b ) => Color.lerp(a, b, t) ?? a;

    return AppSemanticColors(
      revenue: mix(revenue, other.revenue),
      essentialExpense: mix(essentialExpense, other.essentialExpense),
      nonEssentialExpense: mix(nonEssentialExpense, other.nonEssentialExpense),
      subtleBorder: mix(subtleBorder, other.subtleBorder),
      expense: mix(expense, other.expense),
      transfer: mix(transfer, other.transfer),
      investment: mix(investment, other.investment),
      pillarSecurity: mix(pillarSecurity, other.pillarSecurity),
      pillarControl: mix(pillarControl, other.pillarControl),
      pillarCredit: mix(pillarCredit, other.pillarCredit),
      pillarWealth: mix(pillarWealth, other.pillarWealth),
      pillarPlanning: mix(pillarPlanning, other.pillarPlanning),
      healthGood: mix(healthGood, other.healthGood),
      healthAverage: mix(healthAverage, other.healthAverage),
      healthBad: mix(healthBad, other.healthBad),
    );
  }
}
