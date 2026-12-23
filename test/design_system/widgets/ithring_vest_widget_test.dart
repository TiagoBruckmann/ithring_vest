import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/style/app_images.dart';
import 'package:ithring_vest/design_system/widgets/ithring_vest_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  String? assetName( WidgetTester tester ) {
    final image = tester.widget<Image>( find.byType( Image ) ).image;
    return ( image is AssetImage ) ? image.assetName : null;
  }

  group( 'IthringVestWidget', () {
    testWidgets( 'should use the light logo in the light theme', ( tester ) async {
      // Arrange / Act
      await pumpApp( tester, const IthringVestWidget() );

      // Assert
      expect( assetName( tester ), AppImages.logoAndTitleLightMode );
      expect( tester.widget<Image>( find.byType( Image ) ).height, 70 );
    } );

    testWidgets( 'should use the dark logo in the dark theme', ( tester ) async {
      // Arrange / Act
      await pumpApp( tester, const IthringVestWidget(), themeMode: ThemeMode.dark );

      // Assert
      expect( assetName( tester ), AppImages.logoAndTitleDarkMode );
    } );
  } );
}
