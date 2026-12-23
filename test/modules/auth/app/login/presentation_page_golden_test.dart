@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/style/app_images.dart';
import 'package:ithring_vest/modules/auth/app/login/presentation_page.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  for ( final mode in goldenModes ) {
    testWidgets( 'PresentationPage golden (${mode.name})', ( tester ) async {
      await pumpApp(tester, const PresentationPage(), themeMode: mode);
      await precacheAssets(tester, [mode == ThemeMode.dark ? AppImages.presentationDarkMode : AppImages.presentationLightMode]);
      await precacheImages(tester);

      await expectGolden(tester, "presentation_page", mode);
    } );
  }
}
