import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/routes/paths/auth_path.dart';
import 'package:ithring_vest/core/routes/paths/dash_path.dart';
import 'package:ithring_vest/design_system/style/app_images.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/modules/analysis/routes/analysis_route.dart';
import 'package:ithring_vest/modules/auth/routes/auth_route.dart';
import 'package:ithring_vest/modules/categories/routes/categories_route.dart';
import 'package:ithring_vest/modules/dashboard/routes/dash_route.dart';
import 'package:ithring_vest/modules/financial_health/routes/financial_health_route.dart';
import 'package:ithring_vest/modules/releases/routes/releases_route.dart';
import 'package:ithring_vest/modules/settings/routes/settings_route.dart';
import 'package:ithring_vest/modules/wallet/routes/wallet_route.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class RouterRegister {

  static final GoRouter router = GoRouter(
    navigatorKey: Session.globalContext,
    initialLocation: AuthPath.splashPath.splash,
    errorBuilder: ( context, state ) => _errorRoute( context ),
    redirect: ( context, state ) => _redirect( state.matchedLocation ),
    routes: [
      ...AuthRoute.getInstance().routes,
      ...DashRoute.getInstance().routes,
      ...WalletRoute.getInstance().routes,
      ...CategoriesRoute.getInstance().routes,
      ...ReleasesRoute.getInstance().routes,
      ...AnalysisRoute.getInstance().routes,
      ...FinancialHealthRoute.getInstance().routes,
      ...SettingsRoute.getInstance().routes,
      // ...NewSaleRoute.getInstance().routes,
    ],
  );

  /// Central route guard: pages never check authentication by themselves.
  static String? _redirect( String location ) {
    final splash = AuthPath.splashPath.splash;
    if ( location == splash ) {
      return null;
    }

    final publicPaths = {
      AuthPath.loginPath.presentation,
      AuthPath.loginPath.login,
      AuthPath.registerPath.register,
    };

    final user = Session.user;
    if ( user.id.trim().isEmpty ) {
      return publicPaths.contains(location) ? null : AuthPath.loginPath.presentation;
    }

    if ( !user.isRegisterFinished ) {
      return ( location == AuthPath.registerPath.register ) ? null : AuthPath.registerPath.register;
    }

    return publicPaths.contains(location) ? DashPath().dashboard : null;
  }

  static Widget _errorRoute( BuildContext context ) {

    final theme = Theme.of(context);

    return VerifyConnectionWidget(
      keyAppBar: "routes.app_bar",
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            Image.asset(
              AppImages.logo,
              height: 180,
            ),

            Padding(
              padding: const EdgeInsets.only( top: 25, bottom: 50 ),
              child: Text(
                FlutterI18n.translate(context, "routes.subtitle"),
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ElevatedButton(
                child: Text(
                  FlutterI18n.translate(context, "routes.back_home"),
                ),
                onPressed: () {
                  if ( Session.user.id.trim().isNotEmpty ) {
                    return Session.navigation.go(DashPath().dashboard);
                  }

                  return Session.navigation.go(AuthPath.loginPath.login);
                },
              ),
            ),

          ],
        ),
      ),
    );
  }

}
