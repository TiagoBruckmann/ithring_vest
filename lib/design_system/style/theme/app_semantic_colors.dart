import 'package:flutter/material.dart';
import 'package:ithring_vest/design_system/style/theme/app_colors_dark.dart';
import 'package:ithring_vest/design_system/style/theme/app_colors_light.dart';

/// Product colors that have no slot in [ColorScheme] (category and release kinds, subtle borders).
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

  const AppSemanticColors({
    required this.revenue,
    required this.essentialExpense,
    required this.nonEssentialExpense,
    required this.subtleBorder,
    required this.expense,
    required this.transfer,
    required this.investment,
  });

  static const dark = AppSemanticColors(
    revenue: AppColorsDark.primaryGreen,
    essentialExpense: AppColorsDark.primaryBlue,
    nonEssentialExpense: AppColorsDark.neonPurple,
    subtleBorder: AppColorsDark.elevatedCardBackground,
    expense: AppColorsDark.expenses,
    transfer: AppColorsDark.primaryBlue,
    investment: AppColorsDark.investment,
  );

  static const light = AppSemanticColors(
    revenue: AppColorsLight.primaryGreen,
    essentialExpense: AppColorsLight.primaryBlue,
    nonEssentialExpense: AppColorsLight.primaryPurple,
    subtleBorder: AppColorsLight.neonBlue,
    expense: AppColorsLight.expenses,
    transfer: AppColorsLight.darkBlue,
    investment: AppColorsLight.investment,
  );

  static AppSemanticColors of( BuildContext context ) {
    final theme = Theme.of(context);
    return theme.extension<AppSemanticColors>() ?? ( theme.brightness == Brightness.dark ? dark : light );
  }

  @override
  AppSemanticColors copyWith({ Color? revenue, Color? essentialExpense, Color? nonEssentialExpense, Color? subtleBorder, Color? expense, Color? transfer, Color? investment }) {
    return AppSemanticColors(
      revenue: revenue ?? this.revenue,
      essentialExpense: essentialExpense ?? this.essentialExpense,
      nonEssentialExpense: nonEssentialExpense ?? this.nonEssentialExpense,
      subtleBorder: subtleBorder ?? this.subtleBorder,
      expense: expense ?? this.expense,
      transfer: transfer ?? this.transfer,
      investment: investment ?? this.investment,
    );
  }

  @override
  AppSemanticColors lerp( ThemeExtension<AppSemanticColors>? other, double t ) {
    if ( other is! AppSemanticColors ) {
      return this;
    }

    return AppSemanticColors(
      revenue: Color.lerp(revenue, other.revenue, t) ?? revenue,
      essentialExpense: Color.lerp(essentialExpense, other.essentialExpense, t) ?? essentialExpense,
      nonEssentialExpense: Color.lerp(nonEssentialExpense, other.nonEssentialExpense, t) ?? nonEssentialExpense,
      subtleBorder: Color.lerp(subtleBorder, other.subtleBorder, t) ?? subtleBorder,
      expense: Color.lerp(expense, other.expense, t) ?? expense,
      transfer: Color.lerp(transfer, other.transfer, t) ?? transfer,
      investment: Color.lerp(investment, other.investment, t) ?? investment,
    );
  }
}
