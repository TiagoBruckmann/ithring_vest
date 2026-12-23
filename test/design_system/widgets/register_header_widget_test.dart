import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/register_header_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  Future<ThemeData> pumpHeader( WidgetTester tester, int step ) async {
    await pumpApp(
      tester,
      Scaffold(
        body: RegisterHeaderWidget(
          step: step,
          title: 'pages.login.register_account.welcome',
          subtitle: 'pages.login.register_account.subtitle',
        ),
      ),
    );
    return Theme.of( tester.element( find.byType( RegisterHeaderWidget ) ) );
  }

  List<Color?> avatarColors( WidgetTester tester ) {
    return tester.widgetList<CircleAvatar>( find.byType( CircleAvatar ) ).map( ( avatar ) => avatar.backgroundColor ).toList();
  }

  List<Color?> dividerColors( WidgetTester tester ) {
    return tester.widgetList<Divider>( find.byType( Divider ) ).map( ( divider ) => divider.color ).toList();
  }

  group( 'RegisterHeaderWidget', () {
    testWidgets( 'should render the five steps and the translated texts', ( tester ) async {
      // Arrange / Act
      await pumpHeader( tester, 1 );

      // Assert
      for ( var i = 1; i <= 5; i++ ) {
        expect( find.text( '$i' ), findsOneWidget );
      }
      expect( find.byType( Divider ), findsNWidgets( 4 ) );
      expect( find.text( 'pages.login.register_account.welcome' ), findsNothing );
      expect( find.text( 'pages.login.register_account.subtitle' ), findsNothing );
    } );

    testWidgets( 'should highlight only the steps already reached', ( tester ) async {
      // Arrange / Act
      final theme = await pumpHeader( tester, 3 );

      // Assert
      final active = theme.primaryColor;
      final inactive = theme.colorScheme.onSurface;
      expect( avatarColors( tester ), [active, active, active, inactive, inactive] );
      expect( dividerColors( tester ), [theme.primaryColorDark, theme.primaryColorDark, inactive, inactive] );
    } );

    testWidgets( 'should highlight every step on the last step', ( tester ) async {
      // Arrange / Act
      final theme = await pumpHeader( tester, 5 );

      // Assert
      expect( avatarColors( tester ).every( ( color ) => color == theme.primaryColor ), isTrue );
      expect( dividerColors( tester ).every( ( color ) => color == theme.primaryColorDark ), isTrue );
    } );
  } );
}
