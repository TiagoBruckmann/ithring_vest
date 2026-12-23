import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/design_system/widgets/store_result_listener.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobx/mobx.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/widget_test_helpers.dart';

void main() {
  late Observable<StoreResult?> result;
  late List<StoreSuccess> successes;
  late List<StoreFailure> failures;

  setUp( () {
    result = Observable<StoreResult?>( null );
    successes = [];
    failures = [];
  } );

  Future<void> pumpListener( WidgetTester tester, { bool showSuccessToast = true, bool withCallbacks = true } ) {
    return pumpApp(
      tester,
      Scaffold(
        body: StoreResultListener(
          select: () => result.value,
          showSuccessToast: showSuccessToast,
          onSuccess: ( withCallbacks ) ? successes.add : null,
          onFailure: ( withCallbacks ) ? failures.add : null,
          child: const Text( 'child' ),
        ),
      ),
    );
  }

  Future<void> emit( WidgetTester tester, StoreResult? value ) async {
    runInAction( () => result.value = value );
    await tester.pump();
    await tester.pump( const Duration( milliseconds: 500 ) );
  }

  Finder toast() => find.byType( Icon );

  group( 'StoreResultListener', () {
    testWidgets( 'should render the child', ( tester ) async {
      // Arrange / Act
      await pumpListener( tester );

      // Assert
      expect( find.text( 'child' ), findsOneWidget );
    } );

    testWidgets( 'should show the success toast and call onSuccess', ( tester ) async {
      // Arrange
      await pumpListener( tester );

      // Act
      await emit( tester, const StoreSuccess( 'toast.success.account_created' ) );

      // Assert
      expect( find.byIcon( Icons.check_circle_outline ), findsOneWidget );
      expect( successes.single.message, 'toast.success.account_created' );
      expect( failures, isEmpty );
      await settleToasts( tester );
    } );

    testWidgets( 'should not show a toast for a success without message', ( tester ) async {
      // Arrange
      await pumpListener( tester );

      // Act
      await emit( tester, const StoreSuccess( '' ) );

      // Assert
      expect( toast(), findsNothing );
      expect( successes, hasLength( 1 ) );
    } );

    testWidgets( 'should not show the success toast when it is disabled', ( tester ) async {
      // Arrange
      await pumpListener( tester, showSuccessToast: false );

      // Act
      await emit( tester, const StoreSuccess( 'toast.success.account_created' ) );

      // Assert
      expect( toast(), findsNothing );
      expect( successes, hasLength( 1 ) );
    } );

    testWidgets( 'should show the error toast and call onFailure', ( tester ) async {
      // Arrange
      await pumpListener( tester );

      // Act
      await emit( tester, const StoreFailure( 'toast.error.server' ) );

      // Assert
      expect( find.byIcon( Icons.error_outline ), findsOneWidget );
      expect( failures.single.message, 'toast.error.server' );
      expect( successes, isEmpty );
      await settleToasts( tester );
    } );

    testWidgets( 'should show the toasts even without callbacks', ( tester ) async {
      // Arrange
      await pumpListener( tester, withCallbacks: false );

      // Act
      await emit( tester, const StoreFailure( 'toast.error.server' ) );

      // Assert
      expect( find.byIcon( Icons.error_outline ), findsOneWidget );
      await settleToasts( tester );
    } );

    testWidgets( 'should ignore a null result', ( tester ) async {
      // Arrange
      await pumpListener( tester );
      await emit( tester, const StoreSuccess( '' ) );

      // Act
      await emit( tester, null );

      // Assert
      expect( toast(), findsNothing );
      expect( successes, hasLength( 1 ) );
    } );

    testWidgets( 'should react to every new instance, even with the same message', ( tester ) async {
      // Arrange
      await pumpListener( tester, showSuccessToast: false );

      // Act
      // ignore: prefer_const_constructors — a new instance per action is what triggers the reaction.
      await emit( tester, StoreSuccess( 'same' ) );
      // ignore: prefer_const_constructors — a new instance per action is what triggers the reaction.
      await emit( tester, StoreSuccess( 'same' ) );

      // Assert
      expect( successes, hasLength( 2 ) );
    } );

    testWidgets( 'should stop reacting after being disposed', ( tester ) async {
      // Arrange
      await pumpListener( tester );
      await tester.pumpWidget( const SizedBox.shrink() );

      // Act
      runInAction( () => result.value = const StoreFailure( 'toast.error.server' ) );
      await tester.pump();

      // Assert
      expect( failures, isEmpty );
    } );

    testWidgets( 'should use the same toast helpers as the rest of the app', ( tester ) async {
      // Arrange
      await pumpListener( tester );

      // Act
      showError( 'toast.error.server' );
      await tester.pump();

      // Assert
      expect( find.byIcon( Icons.error_outline ), findsOneWidget );
      await settleToasts( tester );
    } );
  } );
}
