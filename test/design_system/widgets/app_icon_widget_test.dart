import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  group( 'AppIconWidget.colorOf', () {
    test( 'should return null when the icon is null', () {
      // Act
      final color = AppIconWidget.colorOf( null );

      // Assert
      expect( color, isNull );
    } );

    test( 'should return null when the icon has no color', () {
      // Arrange
      const icon = IconEntity( codePoint: 0xe047, fontFamily: 'MaterialIcons' );

      // Act
      final color = AppIconWidget.colorOf( icon );

      // Assert
      expect( color, isNull );
    } );

    test( 'should build the color from the int value', () {
      // Arrange
      const icon = IconEntity( codePoint: 0xe047, fontFamily: 'MaterialIcons', color: 0xFF112233 );

      // Act
      final color = AppIconWidget.colorOf( icon );

      // Assert
      expect( color, const Color( 0xFF112233 ) );
    } );
  } );

  group( 'AppIconWidget.build', () {
    testWidgets( 'should render the fallback icon when the entity is null', ( tester ) async {
      // Arrange
      await pumpApp( tester, const AppIconWidget( icon: null, fallback: Icons.category_outlined, size: 20, color: Colors.red ) );

      // Assert
      final icon = tester.widget<Icon>( find.byType( Icon ) );
      expect( icon.icon, Icons.category_outlined );
      expect( icon.size, 20 );
      expect( icon.color, Colors.red );
    } );

    testWidgets( 'should use the default fallback when none is informed', ( tester ) async {
      // Arrange
      await pumpApp( tester, const AppIconWidget( icon: null ) );

      // Assert
      expect( tester.widget<Icon>( find.byType( Icon ) ).icon, Icons.account_balance_outlined );
    } );

    testWidgets( 'should render a material icon without package and with the entity color', ( tester ) async {
      // Arrange
      const entity = IconEntity( codePoint: 0xe047, fontFamily: 'MaterialIcons', color: 0xFF112233 );
      await pumpApp( tester, const AppIconWidget( icon: entity ) );

      // Assert
      final icon = tester.widget<Icon>( find.byType( Icon ) );
      expect( icon.icon?.codePoint, 0xe047 );
      expect( icon.icon?.fontFamily, 'MaterialIcons' );
      expect( icon.icon?.fontPackage, isNull );
      expect( icon.color, const Color( 0xFF112233 ) );
    } );

    testWidgets( 'should use the font_awesome_flutter package when the family is FontAwesome', ( tester ) async {
      // Arrange
      const entity = IconEntity( codePoint: 0xf015, fontFamily: 'FontAwesomeSolid' );
      await pumpApp( tester, const AppIconWidget( icon: entity, color: Colors.blue ) );

      // Assert
      final icon = tester.widget<Icon>( find.byType( Icon ) );
      expect( icon.icon?.fontPackage, 'font_awesome_flutter' );
      expect( icon.color, Colors.blue );
    } );
  } );
}
