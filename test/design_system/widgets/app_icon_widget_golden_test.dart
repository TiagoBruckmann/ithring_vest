@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  for ( final entry in goldenThemeModes.entries ) {
    testWidgets( 'AppIconWidget should match the ${entry.key} golden', ( tester ) async {
      // Arrange
      await pumpApp( tester, goldenFrame( const Row( children: [AppIconWidget( icon: null, size: 40 ), AppIconWidget( icon: IconEntity( codePoint: 0xe047, fontFamily: 'MaterialIcons', color: 0xFF336699 ), size: 40 )] ) ), themeMode: entry.value );

      // Assert
      await expectLater( find.byKey( goldenKey ), matchesGoldenFile( 'goldens/app_icon_widget_${entry.key}.png' ) );
    } );
  }
}
