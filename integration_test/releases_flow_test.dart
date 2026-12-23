import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';
import 'package:ithring_vest/modules/dashboard/app/dashboard_page.dart';
import 'package:ithring_vest/modules/releases/app/create_release_page.dart';
import 'package:ithring_vest/modules/releases/app/releases_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_harness.dart';
import 'helpers/integration_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness app;
  late List<ReleaseEntity> saved;

  setUpAll(setUpFlowEnvironment);

  setUp( () async {
    app = AppHarness();
    await app.setUp();
    app.signIn(buildUser());
    app.accounts = [
      buildAccount(id: "checking", name: "Nubank", amount: 150000, isDefault: true),
      buildAccount(id: "avenue", name: "Avenue", amount: 10000, coin: usd),
    ];
    app.cards = [buildCard(id: "card", name: "Roxinho", accountId: "checking", spent: 25000)];

    // The "backend" keeps what was saved, so the dashboard shows it after the refresh.
    saved = [];
    when(() => app.releaseUseCase.createRelease(any())).thenAnswer((invocation) async {
      final release = invocation.positionalArguments.first as ReleaseEntity;
      saved.insert(0, release);
      app.releases = List.of(saved);
      return right(release);
    });
  } );

  tearDown( () => app.dispose() );

  Future<void> openReleases( WidgetTester tester ) async {
    await pumpIthringVestApp(tester);
    await tapVisible(tester, find.text(tr("shared.bottom_bar.release")));
  }

  Future<void> fill( WidgetTester tester, { required String amount, required String description } ) async {
    await tester.enterText(find.byType(TextFormField).at(0), amount);
    await tester.enterText(find.byType(TextFormField).at(1), description);
    await hideKeyboard(tester);
  }

  group( 'Releases flow', () {
    testWidgets( 'should register an expense paid with credit and show it in the dashboard', ( tester ) async {
      // Arrange
      await openReleases(tester);
      expect(find.byType(CreateReleasePage), findsOneWidget);

      // Act
      await fill(tester, amount: "8990", description: "Jantar");
      await tapVisible(tester, find.text(tr("payment_method.credit")));
      await tapVisible(tester, find.text(tr("pages.releases.btn.expense")));

      // Assert
      expect(find.byType(DashboardPage), findsOneWidget);
      final release = saved.single;
      expect(release.type, ReleaseTypeEnum.expense);
      expect(release.cardId, "card");
      expect(release.accountId, isEmpty);
      expect(release.categoryId, "house");
      expect(release.amount, 8990);
      expect(find.text("Jantar"), findsOneWidget);
      expect(find.text("- ${formatCoin(8990)}"), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should edit and then delete an expense from the dashboard', ( tester ) async {
      // Arrange
      when(() => app.releaseUseCase.updateRelease(any(), any())).thenAnswer((invocation) async {
        app.releases = [invocation.positionalArguments.last as ReleaseEntity];
        return right(null);
      });
      when(() => app.releaseUseCase.deleteRelease(any())).thenAnswer((_) async {
        app.releases = [];
        return right(null);
      });
      await openReleases(tester);
      await fill(tester, amount: "8990", description: "Jantar");
      await tapVisible(tester, find.text(tr("pages.releases.btn.expense")));

      // Act: edit
      await tapVisible(tester, find.text("Jantar"));
      await tapVisible(tester, find.text(tr("pages.releases.detail.edit")));
      await fill(tester, amount: "9990", description: "Jantar fora");
      await tapVisible(tester, find.text(tr("pages.releases.btn.update")));

      // Assert
      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.text("- ${formatCoin(9990)}"), findsOneWidget);

      // Act: delete
      await tapVisible(tester, find.text("Jantar fora"));
      await tapVisible(tester, find.text(tr("pages.releases.detail.delete")));
      await tapVisible(tester, find.text(tr("shared.btn_confirm")));

      // Assert
      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.text("Jantar fora"), findsNothing);

      await finishFlow(tester);
    } );

    testWidgets( 'should register a revenue in the revenue category', ( tester ) async {
      // Arrange
      await openReleases(tester);

      // Act
      await tapVisible(tester, find.text(tr("pages.releases.types.revenue")));
      await fill(tester, amount: "500000", description: "Salario de maio");
      await tapVisible(tester, find.text(tr("pages.releases.btn.revenue")));

      // Assert
      final release = saved.single;
      expect(release.type, ReleaseTypeEnum.revenue);
      expect(release.accountId, "checking");
      expect(release.categoryId, "salary");
      expect(find.text("+ ${formatCoin(500000)}"), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should transfer between currencies with the amount received informed', ( tester ) async {
      // Arrange
      await openReleases(tester);
      await tapVisible(tester, find.text(tr("pages.releases.types.transfer")));

      // Act
      await fill(tester, amount: "100000", description: "Envio em dolar");
      await tester.enterText(find.byType(TextFormField).at(2), "19826");
      await hideKeyboard(tester);
      await tapVisible(tester, find.text(tr("pages.releases.btn.transfer")));

      // Assert
      final release = saved.single;
      expect(release.type, ReleaseTypeEnum.transfer);
      expect(release.accountId, "checking");
      expect(release.destinationAccountId, "avenue");
      expect(release.amount, 100000);
      expect(release.destinationAmount, 19826);
      expect(release.destinationCoin?.acronym, "USD");

      await finishFlow(tester);
    } );

    testWidgets( 'should buy shares of an asset and show the investment in the dashboard', ( tester ) async {
      // Arrange: R$ 1.000,00 in 10 PETR4 shares, child of "Nubank".
      app.accounts = [
        ...app.accounts,
        buildAccount(id: "petr", name: "PETR4", amount: 100000, father: "checking", isInvestmentAccount: true, qtdStock: 10, hasQtdStock: true),
      ];
      when(() => app.releaseUseCase.createRelease(any(), asset: any(named: "asset"))).thenAnswer((invocation) async {
        final release = invocation.positionalArguments.first as ReleaseEntity;
        saved.insert(0, release);
        app.releases = List.of(saved);
        return right(release);
      });
      await openReleases(tester);
      await tapVisible(tester, find.text(tr("pages.releases.types.investment")));

      // Act
      await fill(tester, amount: "55000", description: "Aporte PETR4");
      await tester.enterText(find.byType(TextFormField).at(2), "5");
      await hideKeyboard(tester);

      // Assert: the new position before saving (R$ 1.550,00 in 15 shares).
      expect(find.text("${tr("pages.releases.asset_after.average_price")}: ${formatCoin(10333)}"), findsOneWidget);

      // Act
      await tapVisible(tester, find.text(tr("pages.releases.btn.investment")));

      // Assert
      final release = saved.single;
      expect(release.type, ReleaseTypeEnum.investment);
      expect(release.operation, InvestmentOperationEnum.buy);
      expect(release.accountId, "checking");
      expect(release.assetAccountId, "petr");
      expect(release.amount, 55000);
      expect(release.quantity, 5);
      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.text("Aporte PETR4"), findsOneWidget);

      await finishFlow(tester);
    } );

    testWidgets( 'should register an expense in a category of another currency with the converted value', ( tester ) async {
      // Arrange: 1 USD = R$ 5,25, fetched with the user data (the "Avenue" account is in USD).
      when(() => app.quoteRepo.getLastRates(any())).thenAnswer((_) async => right([
        ExchangeRateEntity(fromAcronym: "USD", toAcronym: "BRL", rateScaled: QuoteConverter.parseScaled("5.25") ?? BigInt.zero, quotedAt: DateTime.now().toUtc()),
      ]));
      await openReleases(tester);

      // Act: USD 10,00 from "Avenue" in the BRL category "Moradia"
      await tapVisible(tester, find.text("Nubank").first);
      await tapVisible(tester, find.text("Avenue").last);
      await fill(tester, amount: "1000", description: "Mercado em viagem");

      // Assert: pre-filled by the quotation
      expect(find.text(tr("pages.releases.category_amount")), findsOneWidget);
      expect(find.text(formatCoin(5250)), findsOneWidget);

      // Act
      await tapVisible(tester, find.text(tr("pages.releases.btn.expense")));

      // Assert
      final release = saved.single;
      expect(release.accountId, "avenue");
      expect(release.coin.acronym, "USD");
      expect(release.amount, 1000);
      expect(release.categoryId, "house");
      expect(release.categoryAmount, 5250);
      expect(release.categoryCoin?.acronym, "BRL");

      await finishFlow(tester);
    } );

    testWidgets( 'should keep the form when the release is refused', ( tester ) async {
      // Arrange
      when(() => app.releaseUseCase.createRelease(any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.release_category_not_found")));
      await openReleases(tester);

      // Act
      await fill(tester, amount: "1000", description: "Mercado");
      await tapVisible(tester, find.text(tr("pages.releases.btn.expense")));

      // Assert
      expect(find.byType(CreateReleasePage), findsOneWidget);
      expect(find.text(tr("toast.error.release_category_not_found")), findsOneWidget);

      await finishFlow(tester);
    } );
  } );

  group( 'Releases list flow', () {
    /// 20 releases on the 1st of the current month (two pages) and one in the previous month.
    List<ReleaseEntity> monthReleases() {
      final now = DateTime.now();
      return [
        for ( int i = 0; i < 20; i++ )
          ReleaseEntity(
            id: "r$i",
            type: ReleaseTypeEnum.expense,
            description: "Gasto $i",
            amount: 1000 + i,
            date: DateTime(now.year, now.month, 1, 23).subtract(Duration(minutes: i)),
            coin: brl,
            accountId: "checking",
            categoryId: "house",
            paymentMethodId: "pix",
          ),
        ReleaseEntity(
          id: "old",
          type: ReleaseTypeEnum.revenue,
          description: "Salário antigo",
          amount: 500000,
          date: DateTime(now.year, now.month - 1, 5, 12),
          coin: brl,
          accountId: "checking",
          categoryId: "salary",
        ),
      ];
    }

    testWidgets( 'should open every release of the month from the dashboard, loading 15 at a time', ( tester ) async {
      // Arrange
      app.releases = monthReleases();
      await pumpIthringVestApp(tester);
      expect(find.byType(DashboardPage), findsOneWidget);

      // Act
      await tapVisible(tester, find.text(tr("pages.dashboard.see_all")));

      // Assert: the first page, under the header of the day.
      expect(find.byType(ReleasesPage), findsOneWidget);
      final firstDay = DateTime(DateTime.now().year, DateTime.now().month);
      final header = tr("pages.releases.list.day", params: {
        "day": "01",
        "month": firstDay.month.toString().padLeft(2, "0"),
      });
      expect(find.text(header), findsOneWidget);
      expect(find.text("Gasto 0"), findsOneWidget);

      // Act: the end of the list loads the second page.
      await tester.drag(find.byType(ListView), const Offset(0, -5000));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -5000));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("Gasto 19"), findsOneWidget);
      verify(() => app.releaseUseCase.getMonthReleases(any(), after: any(named: "after", that: isNotNull))).called(1);

      // Act: the previous month.
      await tapVisible(tester, find.byTooltip(tr("pages.releases.list.previous_month")));

      // Assert
      expect(find.text("Salário antigo"), findsOneWidget);
      expect(find.text("Gasto 0"), findsNothing);

      await finishFlow(tester);
    } );
  } );
}
