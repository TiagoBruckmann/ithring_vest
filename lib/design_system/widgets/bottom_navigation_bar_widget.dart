import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:ithring_vest/core/routes/paths/analysis_path.dart';
import 'package:ithring_vest/core/routes/paths/categories_path.dart';
import 'package:ithring_vest/core/routes/paths/dash_path.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/core/routes/paths/wallet_path.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class BottomNavigationBarWidget extends StatelessWidget {
  final int selectedIndex;
  const BottomNavigationBarWidget({ super.key, this.selectedIndex = 0 });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    Widget buildNavItem({
      required int index,
      required IconData icon,
      required IconData activeIcon,
      required String label,
    }) {
      final isSelected = selectedIndex == index;
      final activeColor = theme.primaryColor;
      final inactiveColor = theme.colorScheme.onSurface;

      return Expanded(
        child: InkWell(
          onTap: () {
            if ( index == 0 ) {
              Session.navigation.go(DashPath().dashboard);
              return;
            }

            if ( index == 1 ) {
              Session.navigation.go(AnalysisPath().analysis);
              return;
            }

            if ( index == 2 ) {
              Session.navigation.go(ReleasesPath().createRelease);
              return;
            }

            if ( index == 3 ) {
              Session.navigation.go(WalletPath().wallet);
              return;
            }

            if ( index == 4 ) {
              Session.navigation.go(CategoriesPath().categories);
              return;
            }
          },
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              Icon(
                ( isSelected ) ? activeIcon : icon,
                color: ( isSelected ) ? activeColor : inactiveColor,
                size: 24,
              ),

              const SizedBox(height: 4),

              // Always one line: a long label ("Planejamento") is scaled down instead of wrapping,
              // which would make the bar taller.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  FlutterI18n.translate(context, "shared.bottom_bar.$label"),
                  maxLines: 1,
                  style: theme.textTheme.labelMedium!.apply(
                    color: ( isSelected ) ? activeColor : inactiveColor,
                  ),
                ),
              ),

            ],
          ),
        ),
      );
    }
    
    IconData planningIcon() {
      return IconData(
        // ignore: non_const_argument_for_const_parameter
        FontAwesomeIcons.bullseye.codePoint, fontFamily: FontAwesomeIcons.bullseye.fontFamily, fontPackage: FontAwesomeIcons.bullseye.fontPackage,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: AppSemanticColors.of(context).subtleBorder,
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [

              buildNavItem(
                index: 0,
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: "home",
              ),

              buildNavItem(
                index: 1,
                icon: Icons.pie_chart_outline_rounded,
                activeIcon: Icons.pie_chart_rounded,
                label: "analysis",
              ),

              buildNavItem(
                index: 2,
                icon: Icons.add_circle_outline,
                activeIcon: Icons.add_circle,
                label: "release",
              ),

              buildNavItem(
                index: 3,
                icon: Icons.account_balance_wallet_outlined,
                activeIcon: Icons.account_balance_wallet_rounded,
                label: "wallet",
              ),

              buildNavItem(
                index: 4,
                icon: planningIcon(),
                activeIcon: planningIcon(),
                label: "planning",
              ),

            ],
          ),
        ),
      ),
    );
  }
}
