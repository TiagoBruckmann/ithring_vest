@Tags( ['golden'] )
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_cubit.dart';
import 'package:ithring_vest/modules/releases/routes/releases_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/brokerage_fixtures.dart';
import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  final broker = sampleAccount(id: "broker", name: "Conta Rico", amount: 1000000, isDefault: true);
  final vale = sampleAccount(id: "vale", name: "VALE3", amount: 100000, typeAccount: "default_type_account.stock", isInvestmentAccount: true, hasQtdStock: true, qtdStock: 10);
  final valeSale = buildBrokerageOperation(operation: InvestmentOperationEnum.sell, security: "VALE ON NM", ticker: "VALE3", quantity: 5, price: 6000, grossAmount: 30000);
  final note = buildBrokerageNote(operations: [buildBrokerageOperation(isDayTrade: true), valeSale], irrf: 2);
  final unsupported = buildBrokerageNote(operations: [buildBrokerageOperation(market: BrokerageMarketEnum.unsupported, security: "PETRL400 PN")]);

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(env.accountUseCase.getUserAccounts).thenAnswer((_) async => right(const AccountAggregator().buildHierarchy([broker, vale])));
    when(env.documentPicker.pickPdf).thenAnswer((_) async => Uint8List.fromList([1]));
  } );

  tearDown( () async => env.tearDown() );

  Future<void> openPage( WidgetTester tester, ThemeMode mode, { bool pick = true } ) async {
    final router = await pumpRouterApp(
      tester,
      initialLocation: "/",
      themeMode: mode,
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        ...ReleasesRoute.getInstance().routes,
      ],
    );
    unawaited(router.push(ReleasesPath().importBrokerageNote));
    await tester.pumpAndSettle();
    if ( pick ) {
      await tester.tap(find.text("Escolher PDF"));
      await tester.pumpAndSettle();
    }
  }

  for ( final mode in goldenModes ) {
    testWidgets( 'BrokerageImportPage choose the file golden (${mode.name})', ( tester ) async {
      await openPage(tester, mode, pick: false);

      await expectGolden(tester, "brokerage_import_pick", mode);
    } );

    testWidgets( 'BrokerageImportPage password golden (${mode.name})', ( tester ) async {
      when(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => left(InvalidResponseFailure(BrokerageImportCubit.passwordKey)));
      await openPage(tester, mode);
      await tester.enterText(find.byType(TextField), "999");
      await tester.tap(find.text("Abrir nota"));
      await tester.pumpAndSettle();

      await expectGolden(tester, "brokerage_import_password", mode);
    } );

    testWidgets( 'BrokerageImportPage review golden (${mode.name})', ( tester ) async {
      when(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => right([note]));
      await openPage(tester, mode);

      await expectGolden(tester, "brokerage_import_review", mode);
    } );

    testWidgets( 'BrokerageImportPage unsupported note golden (${mode.name})', ( tester ) async {
      when(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => right([unsupported]));
      await openPage(tester, mode);

      await expectGolden(tester, "brokerage_import_unsupported", mode);
    } );
  }
}
