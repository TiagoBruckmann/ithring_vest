import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/quote_converter.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_harness.dart';
import 'helpers/integration_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness app;

  /// USD -> BRL at 5.25 (AwesomeAPI bid), taken now.
  ExchangeRateEntity usdToBrl() {
    return ExchangeRateEntity(
      fromAcronym: "USD",
      toAcronym: "BRL",
      rateScaled: QuoteConverter.parseScaled("5.25") ?? BigInt.zero,
      quotedAt: DateTime.now().toUtc(),
    );
  }

  setUpAll(setUpFlowEnvironment);

  setUp( () async {
    app = AppHarness();
    await app.setUp();
    app
      ..signIn(buildUser())
      ..accounts = [
        buildAccount(id: "main", name: "Itau", amount: 150000, isDefault: true),
        buildAccount(id: "savings", name: "Nubank", amount: 50000, typeAccount: "default_type_account.savings"),
        buildAccount(id: "usd", name: "Wise", amount: 10000, coin: usd),
      ];
  } );

  tearDown( () => app.dispose() );

  group( 'Quotes flow', () {
    testWidgets( 'should show a single patrimony in the user currency when the rate is available', ( tester ) async {
      // Arrange
      when(() => app.quoteRepo.getLastRates(any())).thenAnswer((_) async => right([usdToBrl()]));

      // Act
      await pumpIthringVestApp(tester);

      // Assert
      // R$ 2.000,00 + USD 100.00 x 5.25 = R$ 2.525,00, with no currency apart.
      expect(find.text(formatCoin(252500)), findsOneWidget);
      expect(find.textContaining("USD:"), findsNothing);
      expect(find.textContaining(tr("quotes.updated_at", params: {"time": ""})), findsOneWidget);
      verify(() => app.quoteRepo.getLastRates(["USD-BRL"])).called(1);

      await finishFlow(tester);
    } );

    testWidgets( 'should show the current rate of the account in another currency in the wallet without fetching again', ( tester ) async {
      // Arrange
      when(() => app.quoteRepo.getLastRates(any())).thenAnswer((_) async => right([usdToBrl()]));
      await pumpIthringVestApp(tester);

      // Act
      await tapVisible(tester, find.text(tr("shared.bottom_bar.wallet")));

      // Assert
      expect(find.text(tr("pages.wallet.accounts.exchange_rate")), findsOneWidget);
      expect(find.text("1 USD = ${formatCoin(525)}"), findsOneWidget);
      expect(find.textContaining(tr("quotes.updated_at", params: {"time": ""})), findsOneWidget);
      verify(() => app.quoteRepo.getLastRates(any())).called(1);

      await finishFlow(tester);
    } );

    testWidgets( 'should keep the other currency apart and tell the quotation is unavailable when it fails', ( tester ) async {
      // Arrange
      when(() => app.quoteRepo.getLastRates(any())).thenAnswer((_) async => left(ServerFailure("toast.error.quote_unavailable")));

      // Act
      await pumpIthringVestApp(tester);

      // Assert
      expect(find.text(formatCoin(200000)), findsOneWidget);
      expect(find.text("USD: ${formatCoin(10000, coin: usd)}"), findsOneWidget);
      expect(find.text(tr("quotes.unavailable")), findsOneWidget);
      // A missing quotation is not an error of the screen: no toast.
      expect(find.text(tr("toast.error.quote_unavailable")), findsNothing);

      await finishFlow(tester);
    } );
  } );
}
