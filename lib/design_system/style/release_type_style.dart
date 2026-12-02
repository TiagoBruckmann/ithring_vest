import 'package:flutter/material.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';

/// Color and icon of each kind of release (red expense, green revenue, blue transfer, amber investment).
abstract final class ReleaseTypeStyle {
  static Color colorOf( BuildContext context, ReleaseTypeEnum type ) {
    final colors = AppSemanticColors.of(context);
    return switch ( type ) {
      ReleaseTypeEnum.expense => colors.expense,
      ReleaseTypeEnum.revenue => colors.revenue,
      ReleaseTypeEnum.transfer => colors.transfer,
      ReleaseTypeEnum.investment => colors.investment,
    };
  }

  static IconData iconOf( ReleaseTypeEnum type ) {
    return switch ( type ) {
      ReleaseTypeEnum.expense => Icons.arrow_downward_rounded,
      ReleaseTypeEnum.revenue => Icons.arrow_upward_rounded,
      ReleaseTypeEnum.transfer => Icons.swap_horiz_rounded,
      ReleaseTypeEnum.investment => Icons.trending_up_rounded,
    };
  }
}
