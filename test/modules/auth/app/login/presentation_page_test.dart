import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/routes/paths/auth_path.dart';
import 'package:ithring_vest/design_system/style/app_images.dart';
import 'package:ithring_vest/modules/auth/app/login/presentation_page.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpPresentation( WidgetTester tester, { ThemeMode themeMode = ThemeMode.light } ) async {
    await pumpApp(
      tester,
      const PresentationPage(),
      themeMode: themeMode,
      routes: [AuthPath.registerPath.register, AuthPath.loginPath.login],
    );
  }

  String backgroundImage( WidgetTester tester ) {
    final container = tester.widget<Container>(
      find.descendant(of: find.byType(PresentationPage), matching: find.byType(Container)).first,
    );
    final decoration = container.decoration as BoxDecoration?;
    return ( decoration?.image?.image as AssetImage? )?.assetName ?? "";
  }

  group( 'PresentationPage', () {
    testWidgets( 'should show the four features and the light background in the light theme', ( tester ) async {
      // Arrange / Act
      await pumpPresentation(tester);

      // Assert
      for ( final icon in [Icons.redeem, Icons.credit_card, Icons.insights, Icons.public] ) {
        expect(find.byIcon(icon), findsOneWidget);
      }
      expect(backgroundImage(tester), AppImages.presentationLightMode);
    } );

    testWidgets( 'should use the dark background in the dark theme', ( tester ) async {
      // Arrange / Act
      await pumpPresentation(tester, themeMode: ThemeMode.dark);

      // Assert
      expect(backgroundImage(tester), AppImages.presentationDarkMode);
    } );

    testWidgets( 'should open the register when create account is tapped', ( tester ) async {
      // Arrange
      await pumpPresentation(tester);

      // Act
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(AuthPath.registerPath.register)), findsOneWidget);
    } );

    testWidgets( 'should open the login when the user already has an account', ( tester ) async {
      // Arrange
      await pumpPresentation(tester);

      // Act
      await tester.tap(find.byType(OutlinedButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(routePlaceholder(AuthPath.loginPath.login)), findsOneWidget);
    } );

    testWidgets( 'should ask to close the app instead of going back', ( tester ) async {
      // Arrange
      await pumpPresentation(tester);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(PresentationPage), findsOneWidget);
    } );
  } );
}
