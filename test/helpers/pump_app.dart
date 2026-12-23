import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ithring_vest/core/services/language_service.dart';
import 'package:ithring_vest/design_system/style/theme/themes.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:overlay_support/overlay_support.dart';

/// Text rendered by the placeholder of every route registered in [pumpApp] `routes`,
/// so tests can assert navigation with `find.text( routePlaceholder( path ) )`.
String routePlaceholder( String path ) => 'route:$path';

/// Phone-sized surface used by widget and golden tests.
const Size testScreenSize = Size( 390, 844 );

/// Pumps [child] inside the same shell the app uses (`OverlaySupport`, `MaterialApp.router`
/// with `Session.globalContext` as navigator key, light/dark themes and `flutter_i18n` reading
/// `assets/languages`), so `Session.navigation`, `showCustomDialog` and toasts work in tests.
///
/// - [routes]: extra paths that render [routePlaceholder] (use them to assert `go`/`push`).
/// - [initialExtra]: `extra` passed to the initial route (pages that read `GoRouterState.extra`).
/// - [themeMode]: `ThemeMode.light` or `ThemeMode.dark` (goldens are generated in both).
/// - [textScale]: system font scale (accessibility checks).
Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  ThemeMode themeMode = ThemeMode.light,
  List<String> routes = const [],
  Object? initialExtra,
  double textScale = 1,
  Size screenSize = testScreenSize,
  Locale locale = const Locale( 'pt', 'BR' ),
} ) async {
  GoogleFonts.config.allowRuntimeFetching = false;

  tester.view.physicalSize = screenSize * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown( tester.view.reset );

  final router = GoRouter(
    navigatorKey: Session.globalContext,
    initialLocation: '/',
    initialExtra: initialExtra,
    routes: [
      GoRoute(
        path: '/',
        builder: ( context, state ) => child,
      ),
      for ( final path in routes.where( ( path ) => path != '/' ) )
        GoRoute(
          path: path,
          builder: ( context, state ) => Scaffold( body: Text( routePlaceholder( path ) ) ),
        ),
    ],
  );
  addTearDown( router.dispose );

  await tester.pumpWidget(
    OverlaySupport.global(
      child: MaterialApp.router(
        routerConfig: router,
        theme: Themes.lightTheme,
        darkTheme: Themes.darkTheme,
        themeMode: themeMode,
        locale: locale,
        supportedLocales: const [Locale( 'pt', 'BR' ), Locale( 'en', 'US' )],
        localizationsDelegates: [
          FlutterI18nDelegate(
            translationLoader: FileTranslationLoader(
              basePath: 'assets/languages',
              fallbackFile: 'pt',
              forcedLocale: Locale( locale.languageCode ),
            ),
          ),
          const MaterialLocalisationsDelegate(),
          const CupertinoLocalisationsDelegate(),
        ],
        debugShowCheckedModeBanner: false,
        builder: ( context, appChild ) => MediaQuery(
          data: MediaQuery.of( context ).copyWith( textScaler: TextScaler.linear( textScale ) ),
          child: appChild ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );

  // flutter_i18n loads the json asynchronously; let it finish before the test interacts.
  await tester.pumpAndSettle();
}
