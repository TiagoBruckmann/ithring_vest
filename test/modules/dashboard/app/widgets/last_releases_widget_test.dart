import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/design_system/widgets/release_tile_widget.dart';
import 'package:ithring_vest/modules/dashboard/app/widgets/last_releases_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../helpers/mocks.dart';
import '../../../../helpers/modules_test_helpers.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/widget_test_helpers.dart';

void main() {
  late MockReleaseUseCase useCase;
  late ReleaseMobx store;

  setUp( () {
    useCase = MockReleaseUseCase();
    store = ReleaseMobx(useCase);
  } );

  Future<void> pumpList( WidgetTester tester, { bool isHidden = false } ) {
    return pumpApp(tester, Scaffold(body: LastReleasesWidget(releaseMobx: store, isHidden: isHidden)));
  }

  group( 'LastReleasesWidget', () {
    testWidgets( 'should show the loading while the releases are not loaded', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, List<ReleaseEntity>>>();
      when(useCase.getLastReleases).thenAnswer((_) => completer.future);
      unawaited(store.getLastReleases());

      // Act
      await pumpAppDeferred(tester, Scaffold(body: LastReleasesWidget(releaseMobx: store)));

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      completer.complete(right([]));
      await tester.pumpAndSettle();
    } );

    testWidgets( 'should show the empty month', ( tester ) async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => right([]));
      await store.getLastReleases();

      // Act
      await pumpList(tester);

      // Assert
      expect(find.text("Nenhum lançamento neste mês."), findsOneWidget);
    } );

    testWidgets( 'should show the failure', ( tester ) async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await store.getLastReleases();

      // Act
      await pumpList(tester);

      // Assert
      expect(find.text("Não foi possível carregar os últimos lançamentos."), findsOneWidget);
    } );

    testWidgets( 'should list the releases with the signed amounts', ( tester ) async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => right([
        buildRelease(id: "a"),
        buildRelease(id: "b", type: ReleaseTypeEnum.revenue, description: "Salário", amount: 500000),
        buildRelease(id: "c", type: ReleaseTypeEnum.transfer, description: "Reserva", amount: 10000, destinationCoin: brl),
      ]));
      await store.getLastReleases();

      // Act
      await pumpList(tester);

      // Assert
      expect(find.byType(ReleaseTileWidget), findsNWidgets(3));
      expect(find.text("- R\$ 35,00"), findsOneWidget);
      expect(find.text("+ R\$ 5.000,00"), findsOneWidget);
      // Same currency: only the amount transferred.
      expect(find.text("R\$ 100,00"), findsOneWidget);
      expect(find.text("Almoço"), findsOneWidget);
    } );

    testWidgets( 'should open the detail of the tapped release', ( tester ) async {
      // Arrange
      final release = buildRelease();
      when(useCase.getLastReleases).thenAnswer((_) async => right([release]));
      await store.getLastReleases();
      Object? opened;
      await pumpRouterApp(
        tester,
        initialLocation: "/",
        routes: [
          GoRoute(path: "/", builder: ( context, state ) => Scaffold(body: LastReleasesWidget(releaseMobx: store))),
          GoRoute(
            path: ReleasesPath().releaseDetail,
            builder: ( context, state ) {
              opened = state.extra;
              return const Scaffold();
            },
          ),
        ],
      );

      // Act
      await tester.tap(find.byType(ReleaseTileWidget));
      await tester.pumpAndSettle();

      // Assert
      expect(opened, release);
    } );

    testWidgets( 'should show the amount received of a transfer to another currency, with the amount sent below', ( tester ) async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => right([
        buildRelease(type: ReleaseTypeEnum.transfer, description: "Envio", amount: 100000, destinationAmount: 19826, destinationCoin: usd),
      ]));
      await store.getLastReleases();

      // Act
      await pumpList(tester);

      // Assert
      final received = find.text("\$ 198.26");
      final sent = find.text("R\$ 1.000,00");
      expect(received, findsOneWidget);
      expect(sent, findsOneWidget);
      expect(tester.getTopLeft(sent).dy, greaterThan(tester.getTopLeft(received).dy));
      expect(
        find.bySemanticsLabel(RegExp(r"\$ 198\.26, R\$ 1\.000,00$")),
        findsOneWidget,
      );
    } );

    testWidgets( 'should show an investment with its operation and the value in the currency of the asset below', ( tester ) async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => right([
        buildInvestment(id: "buy", description: "Compra AAPL", amount: 52500, assetAmount: 10000, assetCoin: usd),
        buildInvestment(id: "sell", description: "Venda PETR4", operation: InvestmentOperationEnum.sell, amount: 30000),
      ]));
      await store.getLastReleases();

      // Act
      await pumpList(tester);

      // Assert: the amount of the account, without sign, and the value in USD below.
      expect(find.text("R\$ 525,00"), findsOneWidget);
      expect(find.text("\$ 100.00"), findsOneWidget);
      expect(find.text("R\$ 300,00"), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r"^Investimento · Compra, Compra AAPL, .*, R\$ 525,00, \$ 100\.00$")), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r"^Investimento · Venda, Venda PETR4, .*, R\$ 300,00$")), findsOneWidget);
    } );

    testWidgets( 'should hide both amounts of a transfer to another currency', ( tester ) async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => right([
        buildRelease(type: ReleaseTypeEnum.transfer, amount: 100000, destinationAmount: 19826, destinationCoin: usd),
      ]));
      await store.getLastReleases();

      // Act
      await pumpList(tester, isHidden: true);

      // Assert
      expect(find.text(ReleaseTileWidget.hiddenValue), findsOneWidget);
      expect(find.text("\$ 198.26"), findsNothing);
      expect(find.text("R\$ 1.000,00"), findsNothing);
    } );

    testWidgets( 'should hide the amounts', ( tester ) async {
      // Arrange
      when(useCase.getLastReleases).thenAnswer((_) async => right([buildRelease()]));
      await store.getLastReleases();

      // Act
      await pumpList(tester, isHidden: true);

      // Assert
      expect(find.text(ReleaseTileWidget.hiddenValue), findsOneWidget);
      expect(find.text("- R\$ 35,00"), findsNothing);
    } );
  } );
}
