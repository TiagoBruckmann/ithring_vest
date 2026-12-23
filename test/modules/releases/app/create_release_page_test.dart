import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/routes/paths/dash_path.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/design_system/widgets/bottom_navigation_bar_widget.dart';
import 'package:ithring_vest/modules/releases/app/brokerage_import_page.dart';
import 'package:ithring_vest/modules/releases/routes/releases_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/domain_fixtures.dart';
import '../../../helpers/fixtures/modules_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';
import '../../../helpers/modules_test_helpers.dart';
import '../../../helpers/quote_helpers.dart';

void main() {
  late ModulesTestEnv env;

  setUp( () async {
    env = ModulesTestEnv();
    await env.setUp();
    registerFallbackValue(buildRelease());
    when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(sampleWalletAccounts()));
    when(env.cardUseCase.getCards).thenAnswer((_) async => right(<CardEntity>[sampleCard(), sampleCard(id: "inter_card", name: "Inter Gold", spent: 0)]));
    when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(sampleUserCategories()));
    when(() => env.releaseUseCase.createRelease(any())).thenAnswer((invocation) async => right(invocation.positionalArguments.first as ReleaseEntity));
  } );

  tearDown( () async => env.tearDown() );

  /// Opens the page as a bottom bar tab (no route below it); the save goes to the dashboard.
  Future<void> openPage( WidgetTester tester, { ReleaseTypeEnum? type } ) async {
    await pumpRouterApp(
      tester,
      initialLocation: ReleasesPath().createRelease,
      initialExtra: type,
      routes: [
        GoRoute(path: DashPath().dashboard, builder: ( context, state ) => const Scaffold(body: Text("home"))),
        ...ReleasesRoute.getInstance().routes,
      ],
    );
    await tester.pumpAndSettle();
  }

  Finder field( int index ) => find.byType(TextFormField).at(index);

  Future<void> tapVisible( WidgetTester tester, Finder finder ) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> fillExpense( WidgetTester tester, { String amount = "1999", String description = "Almoço" } ) async {
    await tester.enterText(field(0), amount);
    await tester.enterText(field(1), description);
    await tester.pumpAndSettle();
  }

  ReleaseEntity savedRelease() => verify(() => env.releaseUseCase.createRelease(captureAny())).captured.single as ReleaseEntity;

  group( 'CreateReleasePage (expense)', () {
    testWidgets( 'should open the expense form with the main account, PIX, the first category and today', ( tester ) async {
      // Act
      await openPage(tester);

      // Assert
      expect(find.text("Nova despesa"), findsOneWidget);
      for ( final label in ["Despesa", "Receita", "Transferência"] ) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text("R\$ 0,00"), findsOneWidget);
      expect(find.text("Adicionar parcelamento (em breve)"), findsOneWidget);
      expect(find.text("Moradia"), findsOneWidget);
      // A category in another currency is offered, marked with its ISO code.
      expect(find.text("Viagem"), findsOneWidget);
      expect(find.text("USD"), findsOneWidget);
      expect(find.bySemanticsLabel("Viagem (USD)"), findsOneWidget);
      expect(find.text("Salário"), findsNothing);
      expect(find.text("Valor na moeda da categoria"), findsNothing);
      expect(find.text("Pix"), findsOneWidget);
      expect(find.text("Nubank"), findsOneWidget);
      expect(find.text("Hoje"), findsOneWidget);
      expect(find.text("Agendar (em breve)"), findsOneWidget);
      expect(find.text("Saldo após lançamento"), findsOneWidget);
      expect(find.text("Registrar despesa"), findsOneWidget);
    } );

    testWidgets( 'should show the bottom bar with the release item selected and no back button', ( tester ) async {
      // Act
      await openPage(tester);

      // Assert
      final bar = tester.widget<BottomNavigationBarWidget>(find.byType(BottomNavigationBarWidget));
      expect(bar.selectedIndex, 2);
      expect(find.byIcon(Icons.add_circle), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
    } );

    testWidgets( 'should ask to close the app when the back button is pressed', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text("Nova despesa"), findsOneWidget);
    } );

    testWidgets( 'should open in the tab informed by the route', ( tester ) async {
      // Act
      await openPage(tester, type: ReleaseTypeEnum.revenue);

      // Assert
      expect(find.text("Nova receita"), findsOneWidget);
      expect(find.text("Salário"), findsOneWidget);
    } );

    testWidgets( 'should register the expense, refresh the stores and close the page', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await fillExpense(tester);
      await tapVisible(tester, find.text("Registrar despesa"));

      // Assert
      final release = savedRelease();
      expect(release.type, ReleaseTypeEnum.expense);
      expect(release.amount, 1999);
      expect(release.description, "Almoço");
      expect(release.accountId, "checking");
      expect(release.categoryId, "house");
      expect(release.paymentMethodId, "pix");
      expect(find.text("home"), findsOneWidget);
      verify(env.releaseUseCase.getLastReleases).called(1);
      await dismissToasts(tester);
    } );

    testWidgets( 'should show the validations and not register an empty form', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tapVisible(tester, find.text("Registrar despesa"));

      // Assert
      expect(find.text("O valor deve ser maior que 0."), findsOneWidget);
      expect(find.text("A descrição é obrigatória e deve ter até 100 caracteres."), findsOneWidget);
      verifyNever(() => env.releaseUseCase.createRelease(any()));
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the form and show the failure of the use case', ( tester ) async {
      // Arrange
      when(() => env.releaseUseCase.createRelease(any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.release_category_not_found")));
      await openPage(tester);

      // Act
      await fillExpense(tester);
      await tapVisible(tester, find.text("Registrar despesa"));

      // Assert
      expect(find.text("A categoria não existe no mês da data escolhida. Escolha outra data ou categoria."), findsOneWidget);
      expect(find.text("Nova despesa"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should charge the card chosen in the sheet when the payment is credit', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tapVisible(tester, find.text("Crédito"));
      await tapVisible(tester, find.text("Nubank Roxinho"));
      await tapVisible(tester, find.text("Inter Gold").last);
      await fillExpense(tester);
      await tapVisible(tester, find.text("Registrar despesa"));

      // Assert
      expect(savedRelease().cardId, "inter_card");
      await dismissToasts(tester);
    } );

    testWidgets( 'should show the card limit after the release for credit', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tapVisible(tester, find.text("Crédito"));

      // Assert
      expect(find.text("Cartão"), findsWidgets);
      expect(find.text("Limite disponível após lançamento"), findsOneWidget);
      expect(find.text("R\$ 3.750,00"), findsWidgets);
    } );

    testWidgets( 'should change the account in the sheet and keep it when the sheet is dismissed', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tapVisible(tester, find.text("Nubank"));
      await tapVisible(tester, find.text("Inter").last);
      await tapVisible(tester, find.text("Inter"));
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Inter"), findsOneWidget);
      expect(find.text("Nubank"), findsNothing);
    } );

    testWidgets( 'should warn when the account balance becomes negative', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tester.enterText(field(0), "200000");
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("O saldo da conta ficará negativo."), findsOneWidget);
      // R$ 1.500,00 - R$ 2.000,00: the sign must be shown.
      expect(find.text("-R\$ 500,00"), findsOneWidget);
      expect(find.text("R\$ 500,00"), findsNothing);
    } );

    testWidgets( 'should choose a category hidden in the row through "see all"', ( tester ) async {
      // Arrange
      final categories = [for ( int index = 0; index < 6; index++ ) buildCategory(id: "c$index")];
      when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(categories));
      await openPage(tester);
      expect(find.text("name_c5"), findsNothing);

      // Act
      await tapVisible(tester, find.bySemanticsLabel("Ver todas"));
      await tapVisible(tester, find.text("name_c5").last);

      // Assert
      expect(find.text("name_c5"), findsOneWidget);
      await fillExpense(tester);
      await tapVisible(tester, find.text("Registrar despesa"));
      expect(savedRelease().categoryId, "c5");
      await dismissToasts(tester);
    } );

    testWidgets( 'should keep the category when the "see all" sheet is dismissed', ( tester ) async {
      // Arrange
      final categories = [for ( int index = 0; index < 6; index++ ) buildCategory(id: "c$index")];
      when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(categories));
      await openPage(tester);

      // Act
      await tapVisible(tester, find.bySemanticsLabel("Ver todas"));
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text("name_c1"));

      // Assert
      await fillExpense(tester);
      await tapVisible(tester, find.text("Registrar despesa"));
      expect(savedRelease().categoryId, "c1");
      await dismissToasts(tester);
    } );

    testWidgets( 'should register yesterday and a date chosen in the calendar', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tapVisible(tester, find.text("Ontem"));
      await tapVisible(tester, find.text("Escolher data"));
      await tester.tap(find.text("10"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("OK"));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Escolher data"), findsNothing);
      await fillExpense(tester);
      await tapVisible(tester, find.text("Registrar despesa"));
      expect(savedRelease().date, DateTime(2026, 11, 10, 10, 30));
      await dismissToasts(tester);
    } );

    testWidgets( 'should go back to today after choosing yesterday', ( tester ) async {
      // Arrange
      await openPage(tester);
      await tapVisible(tester, find.text("Ontem"));

      // Act
      await tapVisible(tester, find.text("Hoje"));
      await fillExpense(tester);
      await tapVisible(tester, find.text("Registrar despesa"));

      // Assert
      expect(savedRelease().date, DateTime(2026, 11, 15, 10, 30));
      await dismissToasts(tester);
    } );

    testWidgets( 'should load the categories of the month of a date in the previous month', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, List<CategoryEntity>>>();
      when(() => env.categoryUseCase.getUserCategories(monthKey: "2026-10")).thenAnswer((_) => completer.future);
      await openPage(tester);

      // Act
      await tapVisible(tester, find.text("Escolher data"));
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      await tester.tap(find.text("31"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("OK"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      completer.complete(right([sampleUserCategories()[1]]));
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text("Moradia"), findsOneWidget);
    } );

    testWidgets( 'should keep the date when the calendar is cancelled', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tapVisible(tester, find.text("Escolher data"));
      await tester.tap(find.descendant(of: find.byType(DatePickerDialog), matching: find.byType(TextButton)).first);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Escolher data"), findsOneWidget);
    } );

    testWidgets( 'should show the empty states without accounts, cards and categories', ( tester ) async {
      // Arrange
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right([]));
      when(env.cardUseCase.getCards).thenAnswer((_) async => right(<CardEntity>[]));
      when(() => env.categoryUseCase.getUserCategories()).thenAnswer((_) async => right(<CategoryEntity>[]));
      await openPage(tester);

      // Assert
      expect(find.text("Nenhuma conta ativa disponível."), findsOneWidget);
      expect(find.text("Nenhuma categoria deste tipo no mês. Crie uma em Categorias."), findsOneWidget);
      expect(find.text("Saldo após lançamento"), findsNothing);

      // Act
      await tapVisible(tester, find.text("Crédito"));

      // Assert
      expect(find.text("Nenhum cartão ativo disponível."), findsOneWidget);
    } );
  } );

  group( 'CreateReleasePage (category in another currency)', () {
    testWidgets( 'should ask the value in the category currency when there is no quotation', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tapVisible(tester, find.text("Viagem"));

      // Assert
      expect(find.text("Valor na moeda da categoria"), findsOneWidget);
      expect(find.text("Cotação indisponível: informe quanto o lançamento vale em USD."), findsOneWidget);
      expect(find.text("\$ 0.00"), findsOneWidget);
    } );

    testWidgets( 'should validate and register the value informed in the category currency', ( tester ) async {
      // Arrange
      await openPage(tester);
      await tapVisible(tester, find.text("Viagem"));
      await fillExpense(tester);

      // Act: no value in USD yet
      await tapVisible(tester, find.text("Registrar despesa"));

      // Assert
      expect(find.text("O valor na moeda da categoria deve ser maior que 0."), findsOneWidget);
      verifyNever(() => env.releaseUseCase.createRelease(any()));
      await dismissToasts(tester);

      // Act
      await tester.enterText(field(2), "385");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text("Registrar despesa"));

      // Assert
      final release = savedRelease();
      expect(release.amount, 1999);
      expect(release.coin.acronym, "BRL");
      expect(release.categoryId, "travel");
      expect(release.categoryAmount, 385);
      expect(release.categoryCoin?.acronym, "USD");
      await dismissToasts(tester);
    } );

    testWidgets( 'should pre-fill the converted value and show the quotation', ( tester ) async {
      // Arrange
      env.quoteMobx.snapshot = QuoteSnapshot(rates: [buildRate("BRL", "USD", "0.20", quotedAt: DateTime(2026, 11, 15, 9, 45))]);
      await openPage(tester);
      await tapVisible(tester, find.text("Viagem"));

      // Act
      await tester.enterText(field(0), "1999");
      await tester.pumpAndSettle();

      // Assert: R$ 19,99 x 0.20 = US$ 3.998 -> 4.00 (half-even)
      expect(find.text("\$ 4.00"), findsOneWidget);
      expect(find.text("Convertido pela cotação (1 BRL = \$ 0.20, às 09:45). Ajuste se o valor cobrado foi outro."), findsOneWidget);

      // Act: the user adjusts the value; a new amount no longer replaces it
      await tester.enterText(field(2), "410");
      await tester.enterText(field(0), "2999");
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("\$ 4.10"), findsOneWidget);
    } );

    testWidgets( 'should show a loading while the quotation of the pair is fetched', ( tester ) async {
      // Arrange
      final completer = Completer<Either<Failure, Set<String>>>();
      when(env.quoteRepo.getAvailablePairs).thenAnswer((_) => completer.future);
      await openPage(tester);

      // Act (the progress indicator never settles)
      await tester.tap(find.text("Viagem"));
      await tester.pump();

      // Assert
      expect(find.text("Valor na moeda da categoria"), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Act
      completer.complete(left(ServerFailure("toast.error.server")));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(CircularProgressIndicator), findsNothing);
    } );
  } );

  group( 'CreateReleasePage (revenue and transfer)', () {
    testWidgets( 'should register a revenue in the revenue category', ( tester ) async {
      // Arrange
      await openPage(tester);

      // Act
      await tapVisible(tester, find.text("Receita"));
      await tester.enterText(field(0), "500000");
      await tester.enterText(field(1), "Salário de maio");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text("Registrar receita"));

      // Assert
      expect(find.text("home"), findsOneWidget);
      final release = savedRelease();
      expect(release.type, ReleaseTypeEnum.revenue);
      expect(release.categoryId, "salary");
      expect(release.amount, 500000);
      await dismissToasts(tester);
    } );

    testWidgets( 'should show the revenue sections', ( tester ) async {
      // Act
      await openPage(tester, type: ReleaseTypeEnum.revenue);

      // Assert
      expect(find.text("Adicionar recorrência (em breve)"), findsOneWidget);
      expect(find.text("Receber em"), findsOneWidget);
      expect(find.text("Pagamento"), findsNothing);
      expect(find.text("Saldo após recebimento"), findsOneWidget);
    } );

    testWidgets( 'should transfer to an account in another currency with the amount received', ( tester ) async {
      // Arrange
      await openPage(tester, type: ReleaseTypeEnum.transfer);
      expect(find.text("Nova transferência"), findsOneWidget);
      expect(find.text("Categoria *"), findsNothing);

      // Act
      await tapVisible(tester, find.text("Caixinha"));
      await tapVisible(tester, find.text("Avenue").last);
      expect(find.text("Valor recebido no destino"), findsOneWidget);
      await tester.enterText(field(0), "100000");
      await tester.enterText(field(1), "Envio para a conta em dólar");
      await tester.enterText(field(2), "19826");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text("Transferir valor"));

      // Assert
      final release = savedRelease();
      expect(release.type, ReleaseTypeEnum.transfer);
      expect(release.accountId, "checking");
      expect(release.destinationAccountId, "avenue");
      expect(release.destinationAmount, 19826);
      expect(release.destinationCoin, usd);
      await dismissToasts(tester);
    } );

    testWidgets( 'should validate the amount received at the destination', ( tester ) async {
      // Arrange
      await openPage(tester, type: ReleaseTypeEnum.transfer);
      await tapVisible(tester, find.text("Caixinha"));
      await tapVisible(tester, find.text("Avenue").last);

      // Act
      await tester.enterText(field(0), "100000");
      await tester.enterText(field(1), "Envio");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text("Transferir valor"));

      // Assert
      expect(find.text("O valor deve ser maior que 0."), findsOneWidget);
      verifyNever(() => env.releaseUseCase.createRelease(any()));
      await dismissToasts(tester);
    } );

    testWidgets( 'should change the origin of the transfer in the sheet', ( tester ) async {
      // Arrange
      await openPage(tester, type: ReleaseTypeEnum.transfer);

      // Act
      await tapVisible(tester, find.text("Nubank"));
      await tapVisible(tester, find.text("Inter").last);

      // Assert
      expect(find.text("De (origem)"), findsOneWidget);
      expect(find.text("Inter"), findsOneWidget);
    } );
  } );

  group( 'CreateReleasePage (investment)', () {
    /// R$ 1.000,00 in 10 PETR4 shares, child of "Nubank".
    final petr = sampleAccount(id: "petr", name: "PETR4", father: "checking", amount: 100000, isInvestmentAccount: true, qtdStock: 10, hasQtdStock: true);

    /// USD 500,00 in 2 AAPL shares.
    final aapl = sampleAccount(id: "aapl", name: "AAPL", amount: 50000, coin: usd, isInvestmentAccount: true, qtdStock: 2, hasQtdStock: true);

    /// R$ 200,00 in a fixed income asset (no quantity).
    final cdb = sampleAccount(id: "cdb", name: "CDB", amount: 20000, isInvestmentAccount: true);

    void stubAccounts( List<AccountEntity> items ) {
      when(() => env.accountUseCase.getUserAccounts()).thenAnswer((_) async => right(const AccountAggregator().buildHierarchy(items)));
    }

    setUp( () {
      stubAccounts([sampleAccount(isDefault: true), sampleAccount(id: "inter", name: "Inter", amount: 30000), petr, aapl, cdb]);
      when(() => env.releaseUseCase.createRelease(any(), asset: any(named: "asset"))).thenAnswer((invocation) async => right(invocation.positionalArguments.first as ReleaseEntity));
    } );

    ReleaseEntity savedInvestment() {
      return verify(() => env.releaseUseCase.createRelease(captureAny(), asset: any(named: "asset"))).captured.single as ReleaseEntity;
    }

    testWidgets( 'should open the investment form with a purchase, the first asset and the main account', ( tester ) async {
      // Act
      await openPage(tester, type: ReleaseTypeEnum.investment);

      // Assert
      expect(find.text("Novo investimento"), findsOneWidget);
      expect(find.text("Investimento"), findsOneWidget);
      expect(find.text("Compra"), findsOneWidget);
      expect(find.text("Venda"), findsOneWidget);
      expect(find.text("PETR4"), findsOneWidget);
      expect(find.text("Quantidade *"), findsOneWidget);
      expect(find.text("Você tem 10."), findsOneWidget);
      expect(find.text("Pagar com"), findsOneWidget);
      expect(find.text("Nubank"), findsOneWidget);
      expect(find.text("PETR4 após o lançamento"), findsOneWidget);
      expect(find.text("Saldo após investimento"), findsOneWidget);
      expect(find.text("Registrar investimento"), findsOneWidget);
      expect(find.text("Categoria *"), findsNothing);
      expect(find.text("Adicionar parcelamento (em breve)"), findsNothing);
    } );

    testWidgets( 'should open the import of brokerage notes over the form', ( tester ) async {
      // Arrange
      await openPage(tester, type: ReleaseTypeEnum.investment);

      // Act
      await tapVisible(tester, find.text("Importar nota de corretagem"));

      // Assert
      expect(find.byType(BrokerageImportPage), findsOneWidget);
      expect(find.text("Escolher PDF"), findsOneWidget);

      // Back to the form.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text("Novo investimento"), findsOneWidget);
    } );

    testWidgets( 'should register a purchase with the quantity and show the new position', ( tester ) async {
      // Arrange
      await openPage(tester, type: ReleaseTypeEnum.investment);

      // Act
      await tester.enterText(field(0), "55000");
      await tester.enterText(field(1), "Aporte mensal");
      await tester.enterText(field(2), "5");
      await tester.pumpAndSettle();

      // Assert: R$ 1.550,00 in 15 shares.
      expect(find.text("Valor aplicado: R\$ 1.550,00"), findsOneWidget);
      expect(find.text("Quantidade: 15"), findsOneWidget);
      expect(find.text("Preço médio: R\$ 103,33"), findsOneWidget);

      // Act
      await tapVisible(tester, find.text("Registrar investimento"));

      // Assert
      final release = savedInvestment();
      expect(release.type, ReleaseTypeEnum.investment);
      expect(release.operation, InvestmentOperationEnum.buy);
      expect(release.assetAccountId, "petr");
      expect(release.accountId, "checking");
      expect(release.amount, 55000);
      expect(release.quantity, 5);
      expect(find.text("home"), findsOneWidget);
      await dismissToasts(tester);
    } );

    testWidgets( 'should validate the quantity before registering', ( tester ) async {
      // Arrange
      await openPage(tester, type: ReleaseTypeEnum.investment);
      await tester.enterText(field(0), "55000");
      await tester.enterText(field(1), "Aporte");
      await tester.pumpAndSettle();

      // Assert: no quantity yet, the position can not be calculated.
      expect(find.text("Informe o valor e a quantidade para ver a nova posição."), findsOneWidget);

      // Act
      await tapVisible(tester, find.text("Registrar investimento"));

      // Assert
      expect(find.text("Informe uma quantidade maior que 0, com até 8 casas decimais."), findsOneWidget);
      verifyNever(() => env.releaseUseCase.createRelease(any(), asset: any(named: "asset")));
      await dismissToasts(tester);
    } );

    testWidgets( 'should receive a sale in the account and warn about a sale above the position', ( tester ) async {
      // Arrange
      await openPage(tester, type: ReleaseTypeEnum.investment);

      // Act
      await tapVisible(tester, find.text("Venda"));
      await tester.enterText(field(0), "10000");
      await tester.enterText(field(2), "11");
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Receber em"), findsOneWidget);
      expect(find.text("Saldo após investimento"), findsOneWidget);
      // R$ 1.500,00 + R$ 100,00 received.
      expect(find.text("R\$ 1.600,00"), findsOneWidget);
      expect(find.text("A venda é maior do que a posição do ativo."), findsOneWidget);
    } );

    testWidgets( 'should hide the quantity of an asset without quantity chosen in the sheet', ( tester ) async {
      // Arrange
      await openPage(tester, type: ReleaseTypeEnum.investment);

      // Act
      await tapVisible(tester, find.text("PETR4"));
      await tapVisible(tester, find.text("CDB").last);
      await tester.enterText(field(0), "5000");
      await tester.enterText(field(1), "Aplicação");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text("Registrar investimento"));

      // Assert
      expect(savedInvestment().assetAccountId, "cdb");
      expect(savedInvestment, throwsA(anything));
      await dismissToasts(tester);
    } );

    testWidgets( 'should ask the value in the currency of an asset in another currency', ( tester ) async {
      // Arrange
      await openPage(tester, type: ReleaseTypeEnum.investment);

      // Act
      await tapVisible(tester, find.text("PETR4"));
      await tapVisible(tester, find.text("AAPL").last);

      // Assert
      expect(find.text("Valor na moeda do ativo"), findsOneWidget);
      expect(find.text("Cotação indisponível: informe quanto a operação vale em USD."), findsOneWidget);

      // Act
      await tester.enterText(field(0), "52500");
      await tester.enterText(field(1), "Compra AAPL");
      await tester.enterText(field(2), "1");
      await tester.enterText(field(3), "10000");
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text("Registrar investimento"));

      // Assert
      final release = savedInvestment();
      expect(release.amount, 52500);
      expect(release.assetAmount, 10000);
      expect(release.assetCoin?.acronym, "USD");
      await dismissToasts(tester);
    } );

    testWidgets( 'should pre-fill the value in the currency of the asset with the quotation', ( tester ) async {
      // Arrange
      env.quoteMobx.snapshot = QuoteSnapshot(rates: [buildRate("BRL", "USD", "0.20", quotedAt: DateTime(2026, 11, 15, 9, 45))]);
      await openPage(tester, type: ReleaseTypeEnum.investment);
      await tapVisible(tester, find.text("PETR4"));
      await tapVisible(tester, find.text("AAPL").last);

      // Act
      await tester.enterText(field(0), "50000");
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("\$ 100.00"), findsOneWidget);
      expect(find.text("Convertido pela cotação (1 BRL = \$ 0.20, às 09:45). Ajuste se o valor da operação foi outro."), findsOneWidget);

      // Act: the user adjusts the value.
      await tester.enterText(field(3), "9800");
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("\$ 98.00"), findsOneWidget);
    } );

    testWidgets( 'should change the account that pays the investment in the sheet', ( tester ) async {
      // Arrange
      await openPage(tester, type: ReleaseTypeEnum.investment);

      // Act
      await tapVisible(tester, find.text("Nubank"));

      // Assert: the investment accounts are not offered.
      expect(find.text("CDB"), findsNothing);
      await tapVisible(tester, find.text("Inter").last);
      expect(find.text("Inter"), findsOneWidget);
    } );

    testWidgets( 'should show the empty asset without investment accounts', ( tester ) async {
      // Arrange
      stubAccounts([sampleAccount(isDefault: true)]);

      // Act
      await openPage(tester, type: ReleaseTypeEnum.investment);

      // Assert
      expect(find.text("Nenhum ativo disponível. Cadastre uma conta de investimento na Carteira."), findsOneWidget);
      expect(find.text("Quantidade *"), findsNothing);
    } );
  } );

  group( 'CreateReleasePage (lists in memory)', () {
    testWidgets( 'should open with the lists already in memory without reading them again', ( tester ) async {
      // Arrange
      await tester.runAsync(() => Future.wait([
        env.accountMobx.getAccounts(),
        env.cardMobx.getCards(),
        env.categoryMobx.getCategories(),
        env.paymentMethodMobx.getPaymentMethods(),
      ]));

      // Act
      await openPage(tester);

      // Assert
      expect(find.text("Nubank"), findsWidgets);
      verify(() => env.accountUseCase.getUserAccounts()).called(1);
      verify(env.cardUseCase.getCards).called(1);
      verify(() => env.categoryUseCase.getUserCategories()).called(1);
      verify(env.paymentMethodUseCase.getPaymentMethods).called(1);
    } );
  } );
}
