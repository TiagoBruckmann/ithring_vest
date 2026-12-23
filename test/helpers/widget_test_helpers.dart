import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/icon_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/connection/connection_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'pump_app.dart';

class MockCardUseCase extends Mock implements CardUseCase {}

/// [ConnectionMobx] that never subscribes to the connectivity_plus channels,
/// so `isValidConnection` is driven only by the test (with `runInAction`).
class FakeConnectionMobx extends ConnectionMobx {
  int listenCalls = 0;

  @override
  void listenChangeConnectivityState() {
    listenCalls++;
  }
}

/// Key of the [RepaintBoundary] wrapped by [goldenFrame], used by `matchesGoldenFile`.
const goldenKey = ValueKey<String>( 'golden_frame' );

/// Wraps a widget in a themed [Scaffold] with padding, for golden snapshots.
Widget goldenFrame( Widget child, { bool scroll = false } ) {
  return RepaintBoundary(
    key: goldenKey,
    child: Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all( 16 ),
          child: ( scroll ) ? SingleChildScrollView( child: child ) : child,
        ),
      ),
    ),
  );
}

/// Theme modes used by every golden (`<name>_light.png` / `<name>_dark.png`).
const goldenThemeModes = {
  'light': ThemeMode.light,
  'dark': ThemeMode.dark,
};

/// Same as [pumpApp], but [child] is only inserted after the app (and flutter_i18n) settled.
///
/// Needed for widgets with endless animations (indeterminate `CircularProgressIndicator`),
/// which make the `pumpAndSettle` inside [pumpApp] time out. After it, use `tester.pump()`.
Future<void> pumpAppDeferred(
  WidgetTester tester,
  Widget child, {
  ThemeMode themeMode = ThemeMode.light,
  List<String> routes = const [],
} ) async {
  final notifier = ValueNotifier<Widget>( const SizedBox.shrink() );
  addTearDown( notifier.dispose );

  await pumpApp(
    tester,
    ValueListenableBuilder<Widget>(
      valueListenable: notifier,
      builder: ( context, value, _ ) => value,
    ),
    themeMode: themeMode,
    routes: routes,
  );

  notifier.value = child;
  await tester.pump();
  await tester.pump( const Duration( milliseconds: 300 ) );
}

/// Waits until every overlay_support toast auto-dismisses, so no timer is left pending.
Future<void> settleToasts( WidgetTester tester ) async {
  // The dismiss timer only starts after the entry animation, so finish it first.
  await tester.pump( const Duration( seconds: 1 ) );
  await tester.pump( const Duration( seconds: 5 ) );
  await tester.pumpAndSettle();
}

/// Runs [body] in a zone that records every periodic [Timer] created while pumping, so tests of
/// widgets that start a periodic timer without cancelling it (e.g. `NoEthernetWidget`) can cancel
/// them before the end of the test (the binding fails on pending timers).
class PeriodicTimerTracker {
  final List<Timer> timers = [];

  Future<T> run<T>( Future<T> Function() body ) {
    return runZoned(
      body,
      zoneSpecification: ZoneSpecification(
        createPeriodicTimer: ( self, parent, zone, period, callback ) {
          final timer = parent.createPeriodicTimer( zone, period, callback );
          timers.add( timer );
          return timer;
        },
      ),
    );
  }

  void cancelAll() {
    for ( final timer in timers ) {
      timer.cancel();
    }
    timers.clear();
  }
}

/// Builds a category with money in minor units (cents) and the currency copied from `coins`.
CategoryEntity buildCategory( {
  bool isRevenue = false,
  bool isEssentialExpense = false,
  int valueLimit = 100000,
  int valueSpent = 25050,
  int percentage = 2505,
  IconEntity? icon,
  String coinSymbol = 'R\$',
  String thousandSeparator = '.',
  String decimalSeparator = ',',
  int decimalPlaces = 2,
  String coinAcronym = 'BRL',
} ) {
  return CategoryEntity(
    'category',
    'default_categories.house',
    icon,
    isRevenue,
    isEssentialExpense,
    valueLimit,
    valueSpent,
    percentage,
    decimalPlaces,
    coinSymbol: coinSymbol,
    thousandSeparator: thousandSeparator,
    decimalSeparator: decimalSeparator,
    coinAcronym: coinAcronym,
  );
}
