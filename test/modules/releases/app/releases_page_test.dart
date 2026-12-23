import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/design_system/widgets/release_tile_widget.dart';
import 'package:ithring_vest/modules/releases/app/releases_page.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_day_list_widget.dart';
import 'package:ithring_vest/modules/releases/routes/releases_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late ModulesTestEnv env;

  // releaseNow is 15/11/2026.
  final november = DateTime(2026, 11);
  final october = DateTime(2026, 10);

  /// Three releases in two days of November.
  final twoDays = [
    // The default description is "Almoço".
    buildRelease(id: "a", date: DateTime(2026, 11, 15, 12)),
    buildRelease(id: "b", type: ReleaseTypeEnum.revenue, description: "Salário", amount: 500000, date: DateTime(2026, 11, 15, 9)),
    buildRelease(id: "c", description: "Mercado", amount: 25000, date: DateTime(2026, 11, 14, 18)),
  ];

  /// A full page (15 releases), one per day from the 15th backwards.
  List<ReleaseEntity> fullPage() => [
    for ( int day = 15; day >= 1; day-- )
      buildRelease(id: "p$day", description: "Gasto $day", date: DateTime(2026, 11, day, 12)),
  ];

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
  } );

  tearDown( () async => env.tearDown() );

  void stubPage( DateTime month, List<ReleaseEntity> releases, { ReleaseEntity? after } ) {
    when(() => env.releaseUseCase.getMonthReleases(month, after: after)).thenAnswer((_) async => right(releases));
  }

  Future<void> openPage( WidgetTester tester, { Object? extra, ThemeMode themeMode = ThemeMode.light } ) async {
    await pumpRouterApp(
      tester,
      initialLocation: ReleasesPath().releases,
      initialExtra: extra,
      routes: ReleasesRoute.getInstance().routes,
      themeMode: themeMode,
    );
    await tester.pumpAndSettle();
  }

  group( 'ReleasesPage', () {
    testWidgets( 'should show the loading while the first page is loaded', ( tester ) async {
      // Arrange
      final page = Completer<Either<Failure, List<ReleaseEntity>>>();
      when(() => env.releaseUseCase.getMonthReleases(november)).thenAnswer((_) => page.future);

      // Act
      await pumpRouterApp(tester, initialLocation: ReleasesPath().releases, routes: ReleasesRoute.getInstance().routes, settle: false);
      await tester.pump();

      // Assert
      expect(find.text("Lançamentos"), findsOneWidget);
      expect(find.text("Novembro de 2026"), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      page.complete(right(const []));
      await tester.pumpAndSettle();
    } );

    testWidgets( 'should group the releases of the current month by day, most recent first', ( tester ) async {
      // Arrange
      stubPage(november, twoDays);

      // Act
      await openPage(tester);

      // Assert
      expect(find.text("15/11"), findsOneWidget);
      expect(find.text("14/11"), findsOneWidget);
      expect(find.byType(ReleaseTileWidget), findsNWidgets(3));
      expect(tester.getTopLeft(find.text("15/11")).dy, lessThan(tester.getTopLeft(find.text("Almoço")).dy));
      expect(tester.getTopLeft(find.text("Salário")).dy, lessThan(tester.getTopLeft(find.text("14/11")).dy));
      expect(tester.getTopLeft(find.text("14/11")).dy, lessThan(tester.getTopLeft(find.text("Mercado")).dy));
      // The day is in the header: the tiles show the type.
      expect(find.text("Despesa"), findsNWidgets(2));
      expect(find.text("Receita"), findsOneWidget);
      expect(find.text("- R\$ 35,00"), findsOneWidget);
      expect(find.text("+ R\$ 5.000,00"), findsOneWidget);
    } );

    testWidgets( 'should go to the previous month and back, never after the current one', ( tester ) async {
      // Arrange
      stubPage(november, twoDays);
      stubPage(october, [buildRelease(id: "o", description: "Aluguel", date: DateTime(2026, 10, 5, 12))]);
      await openPage(tester);
      final next = find.byTooltip("Próximo mês");
      expect(tester.widget<IconButton>(find.ancestor(of: find.byIcon(Icons.chevron_right), matching: find.byType(IconButton))).onPressed, isNull);

      // Act
      await tester.tap(find.byTooltip("Mês anterior"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Outubro de 2026"), findsOneWidget);
      expect(find.text("05/10"), findsOneWidget);
      expect(find.text("Aluguel"), findsOneWidget);
      expect(find.text("Almoço"), findsNothing);

      // Act
      await tester.tap(next);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Novembro de 2026"), findsOneWidget);
      expect(find.text("Almoço"), findsOneWidget);
    } );

    testWidgets( 'should show the empty month', ( tester ) async {
      // Act
      await openPage(tester);

      // Assert
      expect(find.text("Nenhum lançamento neste mês."), findsOneWidget);
      expect(find.byType(ReleaseDayListWidget), findsNothing);
    } );

    testWidgets( 'should show the failure and load again on retry', ( tester ) async {
      // Arrange
      when(() => env.releaseUseCase.getMonthReleases(november)).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await openPage(tester);
      expect(find.text("Não foi possível carregar os lançamentos."), findsOneWidget);
      stubPage(november, twoDays);

      // Act
      await tester.tap(find.text("Tentar novamente"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Almoço"), findsOneWidget);
      expect(find.text("Não foi possível carregar os lançamentos."), findsNothing);
    } );

    testWidgets( 'should open with the values hidden by the dashboard and show them on the eye button', ( tester ) async {
      // Arrange
      stubPage(november, twoDays);
      await openPage(tester, extra: true);
      expect(find.text(ReleaseTileWidget.hiddenValue), findsNWidgets(3));
      expect(find.text("- R\$ 35,00"), findsNothing);

      // Act
      await tester.tap(find.byTooltip("Mostrar valores"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(ReleaseTileWidget.hiddenValue), findsNothing);
      expect(find.text("- R\$ 35,00"), findsOneWidget);

      // Act
      await tester.tap(find.byTooltip("Ocultar valores"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(ReleaseTileWidget.hiddenValue), findsNWidgets(3));
    } );

    testWidgets( 'should show the values when the route has no extra', ( tester ) async {
      // Arrange
      stubPage(november, twoDays);

      // Act
      await openPage(tester, extra: "anything");

      // Assert
      expect(find.text(ReleaseTileWidget.hiddenValue), findsNothing);
    } );

    testWidgets( 'should load the next page at the end of the list, keeping the day groups', ( tester ) async {
      // Arrange
      final next = Completer<Either<Failure, List<ReleaseEntity>>>();
      final page = fullPage();
      stubPage(november, page);
      when(() => env.releaseUseCase.getMonthReleases(november, after: page.last)).thenAnswer((_) => next.future);
      await openPage(tester);
      verifyNever(() => env.releaseUseCase.getMonthReleases(november, after: page.last));

      // Act
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pump();
      await tester.pump();

      // Assert: loading the next page at the bottom (just below the visible area).
      verify(() => env.releaseUseCase.getMonthReleases(november, after: page.last)).called(1);
      expect(find.byType(CircularProgressIndicator, skipOffstage: false), findsOneWidget);

      // Act
      next.complete(right([buildRelease(id: "late", description: "Padaria", date: DateTime(2026, 11, 1, 8))]));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();

      // Assert: the 1st of November keeps a single header with both releases.
      expect(find.text("Padaria"), findsOneWidget);
      expect(find.text("01/11"), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      verifyNever(() => env.releaseUseCase.getMonthReleases(november, after: any(named: "after", that: allOf(isNotNull, isNot(page.last)))));
    } );

    testWidgets( 'should keep the list, show a message and load the failed page only on retry', ( tester ) async {
      // Arrange
      final page = fullPage();
      stubPage(november, page);
      when(() => env.releaseUseCase.getMonthReleases(november, after: page.last)).thenAnswer((_) async => left(ServerFailure("toast.error.release_not_found")));
      await openPage(tester);

      // Act
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();

      // Assert: asked once (never again by itself) and offers the retry at the end.
      expect(find.text("Gasto 1"), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text("Não foi possível carregar mais lançamentos. Atualize a lista e tente novamente."), findsOneWidget);
      verify(() => env.releaseUseCase.getMonthReleases(november, after: page.last)).called(1);
      await dismissToasts(tester);

      // Act
      stubPage(november, [buildRelease(id: "late", description: "Padaria", date: DateTime(2026, 11, 1, 8))], after: page.last);
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Tentar novamente"));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Padaria"), findsOneWidget);
      expect(find.text("Tentar novamente"), findsNothing);
    } );

    testWidgets( 'should load the next page right away when the first one does not fill the screen', ( tester ) async {
      // Arrange
      final page = fullPage();
      stubPage(november, page);
      stubPage(november, const [], after: page.last);

      // Act: a tall screen, where 15 releases fit.
      await pumpApp(tester, const ReleasesPage(), screenSize: const Size(390, 3000));
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.releaseUseCase.getMonthReleases(november, after: page.last)).called(1);
    } );

    testWidgets( 'should reload the month on pull to refresh', ( tester ) async {
      // Arrange
      stubPage(november, twoDays);
      await openPage(tester);

      // Act
      await tester.fling(find.text("Almoço"), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.releaseUseCase.getMonthReleases(november)).called(2);
    } );

    testWidgets( 'should reload the empty month on pull to refresh', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tester.fling(find.text("Nenhum lançamento neste mês."), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      // Assert
      verify(() => env.releaseUseCase.getMonthReleases(november)).called(2);
    } );

    testWidgets( 'should show the transfer to another currency with both amounts', ( tester ) async {
      // Arrange
      stubPage(november, [
        buildRelease(type: ReleaseTypeEnum.transfer, description: "Envio", amount: 100000, destinationAmount: 19826, destinationCoin: usd),
      ]);

      // Act
      await openPage(tester);

      // Assert
      expect(find.text("\$ 198.26"), findsOneWidget);
      expect(find.text("R\$ 1.000,00"), findsOneWidget);
      expect(find.text("Transferência"), findsOneWidget);
    } );

    testWidgets( 'should show the English month and day format', ( tester ) async {
      // Arrange
      stubPage(november, twoDays);

      // Act
      await pumpApp(tester, const ReleasesPage(), locale: const Locale("en", "US"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Releases"), findsOneWidget);
      expect(find.text("November 2026"), findsOneWidget);
      expect(find.text("11/15"), findsOneWidget);
    } );
  } );

  group( 'ReleaseDayListWidget.groupByDay', () {
    test( 'should keep the order and start a new group on each local day', () {
      // Act
      final groups = ReleaseDayListWidget.groupByDay(twoDays);

      // Assert
      expect(groups.map((group) => group.$1), [DateTime(2026, 11, 15), DateTime(2026, 11, 14)]);
      expect(groups.first.$2.map((release) => release.id), ["a", "b"]);
      expect(groups.last.$2.map((release) => release.id), ["c"]);
      expect(ReleaseDayListWidget.groupByDay(const []), isEmpty);
    } );

    test( 'should group by the local day of a UTC date', () {
      // Arrange
      final local = DateTime(2026, 11, 15, 0, 30);
      final release = buildRelease(date: local.toUtc());

      // Act / Assert
      expect(ReleaseDayListWidget.groupByDay([release]).single.$1, DateTime(2026, 11, 15));
    } );
  } );

  for ( final mode in goldenModes ) {
    testWidgets( 'ReleasesPage golden (${mode.name})', ( tester ) async {
      stubPage(november, [
        ...twoDays,
        buildRelease(id: "d", type: ReleaseTypeEnum.transfer, description: "Envio para o exterior", amount: 100000, destinationAmount: 19826, destinationCoin: usd, date: DateTime(2026, 11, 14, 10)),
      ]);
      await openPage(tester, themeMode: mode);

      await expectGolden(tester, "releases_page", mode);
    }, tags: ['golden'] );
  }
}
