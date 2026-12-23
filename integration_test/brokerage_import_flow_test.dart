import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_plan.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_operation_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/dashboard/app/dashboard_page.dart';
import 'package:ithring_vest/modules/releases/app/brokerage_import_page.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_harness.dart';
import 'helpers/integration_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness app;
  late List<BrokerageImportPlan> imported;

  const stockType = TypeAccountEntity(id: "stock", name: "default_type_account.stock", decimalPlaces: 0, isInvestmentAccount: true, hasQtdStock: true);
  final pdf = Uint8List.fromList([37, 80, 68, 70]);

  /// Purchase of 100 PETR4 (the note brings only the name of the security) for R$ 3.000,00,
  /// with R$ 1,00 of fees.
  final note = BrokerageNoteEntity(
    id: "13434335000160_1",
    brokerName: "Rico",
    number: "1",
    tradeDate: DateTime(2026, 5, 4),
    coinAcronym: "BRL",
    operations: const [
      BrokerageOperationEntity(
        operation: InvestmentOperationEnum.buy,
        market: BrokerageMarketEnum.spot,
        security: "PETROBRAS PN N2",
        quantity: 100,
        price: 3000,
        grossAmount: 300000,
      ),
    ],
    netAmount: -300100,
  );

  setUpAll( () async {
    await setUpFlowEnvironment();
    registerFallbackValue(BrokerageImportPlan(note: note, items: const []));
  } );

  setUp( () async {
    app = AppHarness();
    await app.setUp();
    app.signIn(buildUser());
    app.accounts = [buildAccount(id: "broker", name: "Conta Rico", amount: 1000000, isDefault: true)];
    when(app.typeAccountUseCase.getAllTypeAccounts).thenAnswer((_) async => right([...typeAccounts, stockType]));
    when(app.documentPicker.pickPdf).thenAnswer((_) async => pdf);
    when(() => app.brokerageNoteUseCase.readNotes(any())).thenAnswer((_) async => left(InvalidResponseFailure(BrokerageImportCubit.passwordKey)));
    when(() => app.brokerageNoteUseCase.readNotes(any(), password: "123")).thenAnswer((_) async => right([note]));

    // The "backend" applies the note: the settlement account pays the net amount and the asset is
    // created with the purchase, so the wallet shows it after the refresh.
    imported = [];
    when(() => app.brokerageNoteUseCase.importNote(any())).thenAnswer((invocation) async {
      final plan = invocation.positionalArguments.first as BrokerageImportPlan;
      imported.add(plan);
      final item = plan.items.single;
      app.accounts = [
        buildAccount(id: "broker", name: "Conta Rico", amount: 1000000 + note.netAmount, isDefault: true),
        buildAccount(
          id: "petr4",
          name: item.normalizedTicker,
          amount: 300100,
          typeAccount: item.type?.name ?? "",
          isInvestmentAccount: true,
          hasQtdStock: true,
          qtdStock: 100,
        ),
      ];
      return right(null);
    });
  } );

  tearDown( () => app.dispose() );

  group( 'Brokerage note import flow', () {
    testWidgets( 'should open a protected note, review it and show the new asset in the wallet', ( tester ) async {
      // Arrange
      await pumpIthringVestApp(tester);
      await tapVisible(tester, find.text(tr("shared.bottom_bar.release")));
      await tapVisible(tester, find.text(tr("pages.releases.types.investment")));

      // Act: open the import and choose the PDF.
      await tapVisible(tester, find.text(tr("pages.brokerage_import.open")));
      expect(find.byType(BrokerageImportPage), findsOneWidget);
      await tapVisible(tester, find.text(tr("pages.brokerage_import.pick.button")));

      // The note is protected: inform the password.
      expect(find.text(tr("pages.brokerage_import.password.title")), findsOneWidget);
      await tester.enterText(find.byType(TextField), "123");
      await tapVisible(tester, find.text(tr("pages.brokerage_import.password.open")));

      // Review: the settlement account is the main one; the ticker is informed by the user.
      expect(find.text("Rico"), findsOneWidget);
      expect(find.text("Conta Rico"), findsOneWidget);
      expect(find.text(tr("validations.invalid.brokerage_ticker")), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, "petr4");
      await hideKeyboard(tester);
      expect(find.text(tr("default_type_account.stock")), findsOneWidget);
      await tapVisible(tester, find.text(tr("pages.brokerage_import.review.import")));

      // Assert: imported into the main account, as an independent stock asset.
      final plan = imported.single;
      expect(plan.note, note);
      expect(plan.settlementAccount?.id, "broker");
      expect(plan.father, isNull);
      expect(plan.items.single.normalizedTicker, "PETR4");
      expect(plan.items.single.type, stockType);
      expect(find.byType(DashboardPage), findsOneWidget);

      // The wallet shows the asset with its cost (fees included).
      await tapVisible(tester, find.text(tr("shared.bottom_bar.wallet")));
      expect(find.text("PETR4"), findsOneWidget);
      expect(find.text(formatCoin(300100)), findsWidgets);

      await finishFlow(tester);
    } );

    testWidgets( 'should import from the dashboard and update its financial health', ( tester ) async {
      // Arrange
      when(() => app.brokerageNoteUseCase.readNotes(any())).thenAnswer((_) async => right([note]));
      when(() => app.brokerageNoteUseCase.getTickers()).thenAnswer((_) async => {"PETROBRAS PN N2": "PETR4"});
      await pumpIthringVestApp(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.dashboard.import_note.title")));
      expect(find.byType(BrokerageImportPage), findsOneWidget);
      await tapVisible(tester, find.text(tr("pages.brokerage_import.pick.button")));
      await tapVisible(tester, find.text(tr("pages.brokerage_import.review.import")));

      // Assert: back to the dashboard, already with the new balance.
      expect(imported, hasLength(1));
      expect(find.byType(BrokerageImportPage), findsNothing);
      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.text(formatCoin(1000000 + note.netAmount)), findsWidgets);

      await finishFlow(tester);
    } );

    testWidgets( 'should not import a note that was already imported', ( tester ) async {
      // Arrange
      when(() => app.brokerageNoteUseCase.readNotes(any())).thenAnswer((_) async => right([note]));
      when(() => app.brokerageNoteUseCase.getTickers()).thenAnswer((_) async => {"PETROBRAS PN N2": "PETR4"});
      when(() => app.brokerageNoteUseCase.importNote(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.brokerage_note_duplicated")));
      await pumpIthringVestApp(tester);
      await tapVisible(tester, find.text(tr("shared.bottom_bar.release")));
      await tapVisible(tester, find.text(tr("pages.releases.types.investment")));
      await tapVisible(tester, find.text(tr("pages.brokerage_import.open")));

      // Act: the remembered ticker fills the operation.
      await tapVisible(tester, find.text(tr("pages.brokerage_import.pick.button")));
      expect(find.text(tr("validations.invalid.brokerage_ticker")), findsNothing);
      await tapVisible(tester, find.text(tr("pages.brokerage_import.review.import")));

      // Assert: the review stays and nothing changed in the accounts.
      expect(find.text(tr("toast.error.brokerage_note_duplicated")), findsOneWidget);
      expect(find.byType(BrokerageImportPage), findsOneWidget);
      expect(app.accounts.map((AccountEntity account) => account.id), ["broker"]);

      await finishFlow(tester);
    } );
  } );
}
