import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_plan.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/routes/paths/dash_path.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/modules/releases/app/brokerage_import_page.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_cubit.dart';
import 'package:ithring_vest/modules/releases/routes/releases_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/brokerage_fixtures.dart';
import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';

void main() {
  late ModulesTestEnv env;

  final bytes = Uint8List.fromList([1, 2, 3]);
  final broker = sampleAccount(id: "broker", name: "Conta Rico", amount: 1000000, isDefault: true);
  final savings = sampleAccount(id: "savings", name: "Caixinha", amount: 50000);
  final vale = sampleAccount(id: "vale", name: "VALE3", amount: 100000, typeAccount: "default_type_account.stock", isInvestmentAccount: true, hasQtdStock: true, qtdStock: 10);

  final valeSale = buildBrokerageOperation(operation: InvestmentOperationEnum.sell, security: "VALE ON NM", ticker: "VALE3", quantity: 5, price: 6000, grossAmount: 30000);
  final note = buildBrokerageNote(operations: [buildBrokerageOperation(isDayTrade: true), valeSale], irrf: 2);
  final second = buildBrokerageNote(id: "13434335000160_2", number: "2", operations: [buildBrokerageOperation(ticker: "TAEE11", security: "TAESA UNT N2")]);

  setUpAll( () {
    registerFallbackValue(BrokerageImportPlan(note: note, items: const []));
  } );

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    when(env.accountUseCase.getUserAccounts).thenAnswer((_) async => right(const AccountAggregator().buildHierarchy([broker, savings, vale])));
    when(env.documentPicker.pickPdf).thenAnswer((_) async => bytes);
    when(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => right([note]));
    when(() => env.brokerageNoteUseCase.importNote(any())).thenAnswer((_) async => right(null));
  } );

  tearDown( () async => env.tearDown() );

  Finder semanticsLabel( String label ) {
    return find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == label);
  }

  /// Opens the page over a "home" route, as the release form opens it.
  Future<void> openPage( WidgetTester tester ) async {
    final router = await pumpRouterApp(
      tester,
      initialLocation: "/",
      routes: [
        GoRoute(path: "/", builder: ( context, state ) => const Scaffold(body: Text("home"))),
        GoRoute(path: DashPath().dashboard, builder: ( context, state ) => const Scaffold(body: Text("dashboard"))),
        ...ReleasesRoute.getInstance().routes,
      ],
    );
    unawaited(router.push(ReleasesPath().importBrokerageNote));
    await tester.pumpAndSettle();
  }

  Future<void> pickFile( WidgetTester tester ) async {
    await tester.tap(find.text("Escolher PDF"));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo( WidgetTester tester, Finder finder ) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  BrokerageImportPlan importedPlan() {
    return verify(() => env.brokerageNoteUseCase.importNote(captureAny())).captured.single as BrokerageImportPlan;
  }

  group( 'BrokerageImportPage choose the file', () {
    testWidgets( 'should explain the import and stay when the choice is canceled', ( tester ) async {
      // Arrange
      when(env.documentPicker.pickPdf).thenAnswer((_) async => null);

      // Act
      await openPage(tester);
      await pickFile(tester);

      // Assert
      expect(find.byType(BrokerageImportPage), findsOneWidget);
      expect(find.text("Importar nota de corretagem"), findsOneWidget);
      expect(find.text("Importe sua nota de corretagem"), findsOneWidget);
      expect(find.text("O arquivo é lido só no seu aparelho e não é salvo."), findsOneWidget);
      verifyNever(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password")));
    } );

    testWidgets( 'should show the loading while the note is read', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, List<BrokerageNoteEntity>>>();
      when(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) => completer.future);
      await openPage(tester);

      // Act
      await tester.tap(find.text("Escolher PDF"));
      await tester.pump();

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text("Escolher PDF"), findsNothing);

      completer.complete(right([note]));
      await tester.pumpAndSettle();
    } );

    testWidgets( 'should tell when the file is not a readable note', ( tester ) async {
      // Arrange
      when(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => left(InvalidResponseFailure("toast.error.brokerage_note_unreadable")));
      await openPage(tester);

      // Act
      await pickFile(tester);

      // Assert
      expect(find.text("Não foi possível ler esta nota. Confira se é uma nota de corretagem em PDF."), findsOneWidget);
      expect(find.text("Escolher PDF"), findsOneWidget);
      await dismissToasts(tester);
    } );
  } );

  group( 'BrokerageImportPage password', () {
    testWidgets( 'should ask the password, tell a wrong one and open the note with the right one', ( tester ) async {
      // Arrange
      const passwordFailure = InvalidResponseFailure.new;
      when(() => env.brokerageNoteUseCase.readNotes(any())).thenAnswer((_) async => left(passwordFailure(BrokerageImportCubit.passwordKey)));
      when(() => env.brokerageNoteUseCase.readNotes(any(), password: "999")).thenAnswer((_) async => left(passwordFailure(BrokerageImportCubit.passwordKey)));
      await openPage(tester);

      // Act / Assert: protected note.
      await pickFile(tester);
      expect(find.text("Nota protegida"), findsOneWidget);
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.obscureText, isTrue);

      // Show and hide the password.
      await tester.tap(find.byTooltip("Mostrar senha"));
      await tester.pump();
      expect(tester.widget<EditableText>(find.byType(EditableText)).obscureText, isFalse);
      await tester.tap(find.byTooltip("Ocultar senha"));
      await tester.pump();

      // An empty password is not sent.
      await tester.tap(find.text("Abrir nota"));
      await tester.pumpAndSettle();
      verifyNever(() => env.brokerageNoteUseCase.readNotes(any(), password: "999"));

      // Wrong password.
      await tester.enterText(find.byType(TextField), "999");
      await tester.tap(find.text("Abrir nota"));
      await tester.pumpAndSettle();
      expect(find.text("Senha incorreta."), findsOneWidget);

      // Right password, sent from the keyboard.
      await tester.enterText(find.byType(TextField), "123");
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text("Rico"), findsOneWidget);
      verify(() => env.brokerageNoteUseCase.readNotes(bytes, password: "123")).called(1);
    } );

    testWidgets( 'should go back to the choice of the file', ( tester ) async {
      // Arrange
      when(() => env.brokerageNoteUseCase.readNotes(any())).thenAnswer((_) async => left(InvalidResponseFailure(BrokerageImportCubit.passwordKey)));
      await openPage(tester);
      await pickFile(tester);

      // Act
      await tester.tap(find.text("Escolher outro arquivo"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Escolher PDF"), findsOneWidget);
    } );
  } );

  group( 'BrokerageImportPage review', () {
    testWidgets( 'should show the totals of the note and each operation', ( tester ) async {
      // Act
      await openPage(tester);
      await pickFile(tester);

      // Assert: summary.
      expect(find.text("Rico"), findsOneWidget);
      expect(find.text("Nota 1 · 10/11/2026 · BRL"), findsOneWidget);
      expect(semanticsLabel("Valor das operações: R\$ 2.700,00"), findsOneWidget);
      expect(semanticsLabel("Taxas: R\$ 1,00"), findsOneWidget);
      expect(semanticsLabel("IR retido na fonte: R\$ 0,02"), findsOneWidget);
      expect(semanticsLabel("Líquido a pagar: R\$ 2.701,02"), findsOneWidget);
      // Settlement account: the default one.
      expect(find.text("Conta Rico"), findsOneWidget);
      // The new asset is independent by default.
      expect(find.text("Os novos ativos serão contas independentes"), findsOneWidget);

      // Operations.
      await scrollTo(tester, find.text("VALE ON NM"));
      expect(find.text("Compra"), findsOneWidget);
      expect(find.text("Venda"), findsOneWidget);
      expect(find.text("Day trade"), findsOneWidget);
      expect(find.text("Novo ativo"), findsOneWidget);
      expect(find.text("Ativo existente"), findsOneWidget);
      // Fee split by value: 3.000,00 and 300,00 share 1,00.
      expect(semanticsLabel("Quantidade 100, preço R\$ 30,00, taxas R\$ 0,91, total R\$ 3.000,91"), findsOneWidget);
      expect(semanticsLabel("Quantidade 5, preço R\$ 60,00, taxas R\$ 0,09, total R\$ 299,91"), findsOneWidget);
      // The first operation has no ticker in the note.
      expect(find.text("Informe o ticker do ativo."), findsOneWidget);
    } );

    testWidgets( 'should fill the ticker and the type and import the note into the chosen accounts', ( tester ) async {
      // Arrange
      await openPage(tester);
      await pickFile(tester);

      // Act: settlement account.
      await tester.tap(find.text("Conta Rico"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Caixinha").last);
      await tester.pumpAndSettle();

      // Father of the new assets.
      await tester.tap(find.text("Os novos ativos serão contas independentes"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Conta Rico").last);
      await tester.pumpAndSettle();

      // Ticker typed by the user: the type is suggested by it.
      await scrollTo(tester, find.text("Escolha o tipo"));
      await tester.enterText(find.byType(TextFormField).first, "PETR4");
      await tester.pumpAndSettle();
      expect(find.text("Informe o ticker do ativo."), findsNothing);
      expect(find.text("Ações"), findsOneWidget);

      // The user picks the type again in the sheet.
      await tester.tap(find.text("Ações"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Ações").last);
      await tester.pumpAndSettle();

      await scrollTo(tester, find.text("Importar nota"));
      await tester.tap(find.text("Importar nota"));
      await tester.pumpAndSettle();

      // Assert
      final plan = importedPlan();
      expect(plan.settlementAccount?.id, "savings");
      expect(plan.father?.id, "broker");
      expect(plan.items.first.ticker, "PETR4");
      expect(plan.items.first.type?.name, "default_type_account.stock");
      expect(plan.items.last.asset?.id, "vale");
      expect(find.text("dashboard"), findsOneWidget);
      // The financial health is loaded again with the new positions.
      verify(() => env.analysisUseCase.getPastMonths(coinAcronym: any(named: "coinAcronym"))).called(1);
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the review when the import fails', ( tester ) async {
      // Arrange
      when(() => env.brokerageNoteUseCase.importNote(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.brokerage_note_duplicated")));
      when(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => right([second]));
      await openPage(tester);
      await pickFile(tester);

      // Act
      await scrollTo(tester, find.text("Importar nota"));
      await tester.tap(find.text("Importar nota"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Esta nota já foi importada."), findsOneWidget);
      expect(find.text("Importar nota"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should go through several notes and leave without imports when every note is skipped', ( tester ) async {
      // Arrange
      when(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => right([note, second]));
      await openPage(tester);
      await pickFile(tester);
      expect(find.text("Nota 1 de 2"), findsOneWidget);

      // Act
      await scrollTo(tester, find.text("Pular esta nota"));
      await tester.tap(find.text("Pular esta nota"));
      await tester.pumpAndSettle();
      expect(find.text("Nota 2 de 2"), findsOneWidget);
      await scrollTo(tester, find.text("Pular esta nota"));
      await tester.tap(find.text("Pular esta nota"));
      await tester.pumpAndSettle();

      // Assert: back to the screen that opened the import.
      expect(find.text("home"), findsOneWidget);
      verifyNever(() => env.brokerageNoteUseCase.importNote(any()));
    } );

    testWidgets( 'should not import a note with unsupported operations or totals that do not add up', ( tester ) async {
      // Arrange
      final option = buildBrokerageOperation(market: BrokerageMarketEnum.unsupported, security: "PETRL400 PN");
      final unsupported = buildBrokerageNote(operations: [option]);
      final unbalanced = buildBrokerageNote(id: "x", number: "3", operations: [buildBrokerageOperation(ticker: "TAEE11")], netAmount: 0);
      when(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => right([unsupported, unbalanced]));
      await openPage(tester);
      await pickFile(tester);

      // Assert: unsupported.
      expect(find.text("Esta nota tem operações que ainda não podem ser importadas (opções, termo ou futuro)."), findsOneWidget);
      await scrollTo(tester, find.text("Importar nota"));
      expect(find.text("Não suportada"), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, "Importar nota")).onPressed, isNull);

      // Unbalanced.
      await tester.tap(find.text("Pular esta nota"));
      await tester.pumpAndSettle();
      expect(find.text("Os totais da nota não conferem. Ela não pode ser importada."), findsOneWidget);
      await scrollTo(tester, find.text("Importar nota"));
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, "Importar nota")).onPressed, isNull);
    } );

    testWidgets( 'should ask for a settlement account when there is none in the currency of the note', ( tester ) async {
      // Arrange: only a USD note.
      final usdNote = buildBrokerageNote(id: "avenue", number: "", brokerName: "Avenue Securities", coinAcronym: "USD", operations: [buildBrokerageOperation(ticker: "AAPL")]);
      when(() => env.brokerageNoteUseCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => right([usdNote]));
      await openPage(tester);

      // Act
      await pickFile(tester);

      // Assert
      expect(find.text("10/11/2026 · USD"), findsOneWidget);
      expect(semanticsLabel("Taxas: USD 1,00"), findsOneWidget);
      expect(find.text("Nenhuma conta ativa na moeda da nota"), findsOneWidget);
      await scrollTo(tester, find.text("Importar nota"));
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, "Importar nota")).onPressed, isNull);
    } );
  } );
}
