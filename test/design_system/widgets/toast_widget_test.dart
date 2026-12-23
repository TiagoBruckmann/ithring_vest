import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  Future<ThemeData> pumpPage( WidgetTester tester ) async {
    await pumpApp( tester, const Scaffold( body: Text( 'page' ) ) );
    return Theme.of( tester.element( find.text( 'page' ) ) );
  }

  Future<void> showAndPump( WidgetTester tester, VoidCallback show ) async {
    show();
    await tester.pump();
    await tester.pump( const Duration( milliseconds: 500 ) );
  }

  Color? toastBackground( WidgetTester tester, IconData icon ) {
    final container = tester.widget<Container>(
      find.ancestor( of: find.byIcon( icon ), matching: find.byType( Container ) ).first,
    );
    return ( container.decoration as BoxDecoration? )?.color;
  }

  group( 'toast helpers', () {
    testWidgets( 'showSuccess should show the translated message with the success colors', ( tester ) async {
      // Arrange
      final theme = await pumpPage( tester );

      // Act
      await showAndPump( tester, () => showSuccess( 'toast.error.invalid_fields_red_validations' ) );

      // Assert
      expect( find.byIcon( Icons.check_circle_outline ), findsOneWidget );
      expect( find.text( 'Campos inválidos, verifique as validações em vermelho e tente novamente.' ), findsOneWidget );
      expect( toastBackground( tester, Icons.check_circle_outline ), theme.colorScheme.onSecondary );
      final text = tester.widget<Text>( find.text( 'Campos inválidos, verifique as validações em vermelho e tente novamente.' ) );
      expect( text.style?.color, theme.scaffoldBackgroundColor );
      await settleToasts( tester );
    } );

    testWidgets( 'showError should use the error color', ( tester ) async {
      // Arrange
      final theme = await pumpPage( tester );

      // Act
      await showAndPump( tester, () => showError( 'error' ) );

      // Assert
      expect( toastBackground( tester, Icons.error_outline ), theme.colorScheme.error );
      await settleToasts( tester );
    } );

    testWidgets( 'showWarning should use the warning color', ( tester ) async {
      // Arrange
      final theme = await pumpPage( tester );

      // Act
      await showAndPump( tester, () => showWarning( 'warning' ) );

      // Assert
      expect( toastBackground( tester, Icons.warning_amber_outlined ), theme.colorScheme.onTertiary );
      await settleToasts( tester );
    } );

    testWidgets( 'showInfo should use the info color', ( tester ) async {
      // Arrange
      final theme = await pumpPage( tester );

      // Act
      await showAndPump( tester, () => showInfo( 'info' ) );

      // Assert
      expect( toastBackground( tester, Icons.info_outline ), theme.colorScheme.tertiaryContainer );
      await settleToasts( tester );
    } );

    testWidgets( 'should show the subtitle with its translation params', ( tester ) async {
      // Arrange
      await pumpPage( tester );

      // Act
      await showAndPump( tester, () => showInfo(
        'title',
        subtitle: 'subtitle',
        titleTranslationParams: {'name': 'x'},
        subtitleTranslationParams: {'name': 'y'},
      ) );

      // Assert
      expect( find.text( 'title' ), findsOneWidget );
      expect( find.text( 'subtitle' ), findsOneWidget );
      await settleToasts( tester );
    } );

    testWidgets( 'should dismiss automatically after the informed seconds', ( tester ) async {
      // Arrange
      await pumpPage( tester );
      await showAndPump( tester, () => showWarning( 'warning', seconds: 1 ) );

      // Act
      await tester.pump( const Duration( seconds: 2 ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( 'warning' ), findsNothing );
    } );

    testWidgets( 'should dismiss when tapped', ( tester ) async {
      // Arrange
      await pumpPage( tester );
      await showAndPump( tester, () => showError( 'error' ) );

      // Act
      await tester.tap( find.text( 'error' ) );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( 'error' ), findsNothing );
      await settleToasts( tester );
    } );

    testWidgets( 'should dismiss when swiped up', ( tester ) async {
      // Arrange
      await pumpPage( tester );
      await showAndPump( tester, () => showError( 'error' ) );

      // Act
      await tester.fling( find.text( 'error' ), const Offset( 0, -100 ), 1000 );
      await tester.pumpAndSettle();

      // Assert
      expect( find.text( 'error' ), findsNothing );
      await settleToasts( tester );
    } );

    testWidgets( 'should stay visible when swiped down', ( tester ) async {
      // Arrange
      await pumpPage( tester );
      await showAndPump( tester, () => showError( 'error' ) );

      // Act
      await tester.fling( find.text( 'error' ), const Offset( 0, 100 ), 1000 );
      await tester.pump( const Duration( milliseconds: 500 ) );

      // Assert
      expect( find.text( 'error' ), findsOneWidget );
      await settleToasts( tester );
    } );
  } );

  group( 'ToastWidget', () {
    testWidgets( 'should fall back to the scaffold background and white text without custom colors', ( tester ) async {
      // Arrange
      final theme = await pumpPage( tester );

      // Act
      await showAndPump( tester, () => ToastWidget( 'plain', Icons.star, 1 ).showToastWidget() );

      // Assert
      expect( toastBackground( tester, Icons.star ), theme.scaffoldBackgroundColor );
      expect( tester.widget<Icon>( find.byIcon( Icons.star ) ).color, Colors.white );
      expect( tester.widget<Text>( find.text( 'plain' ) ).style?.color, Colors.white );
      await settleToasts( tester );
    } );
  } );
}
