@Tags( ['golden'] )
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:overlay_support/overlay_support.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  final toasts = <String, void Function()>{
    'success': () => showSuccess( 'toast.error.invalid_fields_red_validations' ),
    'error': () => showError( 'toast.error.invalid_fields_red_validations', subtitle: 'Lorem ipsum dolor sit amet.' ),
    'warning': () => showWarning( 'toast.error.invalid_fields_red_validations' ),
    'info': () => showInfo( 'toast.error.invalid_fields_red_validations' ),
  };

  for ( final entry in goldenThemeModes.entries ) {
    for ( final toast in toasts.entries ) {
      testWidgets(
        '${toast.key} toast should match the ${entry.key} golden',
        ( tester ) async {
          // Arrange
          await pumpApp( tester, const Scaffold( body: SizedBox.expand() ), themeMode: entry.value );

          // Act
          toast.value();
          await tester.pump();
          await tester.pump( const Duration( milliseconds: 600 ) );

          // Assert
          await expectLater(
            find.byType( OverlaySupport ),
            matchesGoldenFile( 'goldens/toast_widget_${toast.key}_${entry.key}.png' ),
          );
          await settleToasts( tester );
        },
      );
    }
  }
}
