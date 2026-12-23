import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_batch.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_plan.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/brokerage_note_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixed_clock.dart';
import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/brokerage_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockBrokerageNoteRepo repo;
  late MockMonthlySummaryRepo summaryRepo;
  late BrokerageNoteUseCase useCase;

  final settlement = buildAccount(id: "broker", amount: 1000000);

  setUpAll( () {
    registerFallbackValue(BrokerageImportBatch(note: buildBrokerageNote(), settlementAccount: settlement, newAssets: const [], releases: const [], items: const [], fees: const []));
    registerFallbackValue(Uint8List(0));
  } );

  setUp( () {
    repo = MockBrokerageNoteRepo();
    summaryRepo = MockMonthlySummaryRepo();
    useCase = BrokerageNoteUseCase(repo, summaryRepo, FixedClock(releaseNow));
    when(() => summaryRepo.deleteMonth(any())).thenAnswer((_) async => right(null));
    when(() => repo.importNote(any())).thenAnswer((_) async => right(null));
    when(() => repo.saveTickers(any())).thenAnswer((_) async {});
  } );

  BrokerageImportPlan plan( BrokerageNoteEntity note, List<BrokerageImportItem> items, { AccountEntity? account, AccountEntity? father } ) {
    return BrokerageImportPlan(note: note, items: items, settlementAccount: account ?? settlement, father: father);
  }

  BrokerageImportBatch savedBatch() => verify(() => repo.importNote(captureAny())).captured.single as BrokerageImportBatch;

  Future<void> expectRefused( BrokerageImportPlan plan, String key ) async {
    final result = await useCase.importNote(plan);
    expect(result.getLeft().toNullable(), isA<BusinessRuleFailure>().having((failure) => failure.message, "message", key));
    verifyNever(() => repo.importNote(any()));
  }

  group( 'BrokerageNoteUseCase.readNotes and getTickers', () {
    test( 'should delegate to the repo', () async {
      // Arrange
      final bytes = Uint8List.fromList([1, 2]);
      when(() => repo.readNotes(bytes, password: "123")).thenAnswer((_) async => right([buildBrokerageNote()]));
      when(() => repo.getTickers()).thenAnswer((_) async => {"PETROBRAS PN N2": "PETR4"});

      // Act / Assert
      expect(( await useCase.readNotes(bytes, password: "123") ).getRight().toNullable(), [buildBrokerageNote()]);
      expect(await useCase.getTickers(), {"PETROBRAS PN N2": "PETR4"});
    } );
  } );

  group( 'BrokerageNoteUseCase.importNote', () {
    test( 'should create the asset with the fees in the cost and save the purchase release', () async {
      // Arrange: purchase of 3.000,00 with 1,00 of fees.
      final note = buildBrokerageNote();

      // Act
      final result = await useCase.importNote(plan(note, [buildImportItem()]));

      // Assert
      expect(result.isRight(), isTrue);
      final batch = savedBatch();
      final asset = batch.newAssets.single;
      expect(asset.name, "PETR4");
      expect(asset.ticker, "PETR4");
      expect(asset.id, hasLength(20));
      expect(asset.isInvestmentAccount, isTrue);
      expect(asset.typeAccount, "default_type_account.stock");
      expect(asset.coinAcronym, "BRL");
      expect(asset.father, isEmpty);

      final release = batch.releases.single;
      expect(release.type, ReleaseTypeEnum.investment);
      expect(release.operation, InvestmentOperationEnum.buy);
      expect(release.amount, 300100);
      expect(release.assetAmount, 300100);
      expect(release.quantity, 100);
      expect(release.accountId, "broker");
      expect(release.assetAccountId, asset.id);
      expect(release.coin.acronym, "BRL");
      expect(release.assetCoin?.acronym, "BRL");
      expect(release.brokerageNoteId, note.id);
      expect(release.isDayTrade, isFalse);
      expect(release.description, "PETR4 · Rico 1");
      expect(release.date, DateTime(2026, 11, 10, 12));
      expect(batch.fees, [100]);
      expect(batch.items.single.normalizedTicker, "PETR4");
      // The note is in the current month: no cached summary is discarded.
      verifyNever(() => summaryRepo.deleteMonth(any()));
      // The ticker typed for a security without ticker is kept as a suggestion.
      verify(() => repo.saveTickers({"PETROBRAS PN N2": "PETR4"})).called(1);
    } );

    test( 'should create one asset per ticker under the father and apply purchases before sales', () async {
      // Arrange: day trade (sale listed first), fees of 2,00 split between the operations.
      final sale = buildBrokerageOperation(operation: InvestmentOperationEnum.sell, grossAmount: 310000, isDayTrade: true);
      final purchase = buildBrokerageOperation(isDayTrade: true);
      final note = buildBrokerageNote(operations: [sale, purchase], fees: 200);
      final father = buildAccount(id: "father");

      // Act
      final result = await useCase.importNote(plan(note, [buildImportItem(operation: sale), buildImportItem(operation: purchase)], father: father));

      // Assert
      expect(result.isRight(), isTrue);
      final batch = savedBatch();
      expect(batch.newAssets, hasLength(1));
      expect(batch.newAssets.single.father, "father");
      expect(batch.releases.map((release) => release.operation), [InvestmentOperationEnum.buy, InvestmentOperationEnum.sell]);
      // 2,00 split by value: 0,98 on the purchase and 1,02 on the sale.
      expect(batch.fees, [98, 102]);
      expect(batch.releases.first.amount, 300098);
      expect(batch.releases.last.amount, 309898);
      expect(batch.releases.every((release) => release.isDayTrade), isTrue);
    } );

    test( 'should use an existing asset and keep the position of an asset without quantity', () async {
      // Arrange
      final asset = buildAsset(id: "fund", hasQuantity: false);
      final note = buildBrokerageNote(fees: 0);

      // Act
      await useCase.importNote(plan(note, [buildImportItem().copyWith(asset: asset)]));

      // Assert
      final batch = savedBatch();
      expect(batch.newAssets, isEmpty);
      expect(batch.releases.single.assetAccountId, "fund");
      expect(batch.releases.single.quantity, 0);
    } );

    test( 'should import a USD note into a USD account and asset, without a note number', () async {
      // Arrange
      final account = buildAccount(id: "avenue", coin: usd);
      final note = buildBrokerageNote(id: "avenue_x", number: "", brokerName: "Avenue Securities", coinAcronym: "USD", operations: [buildBrokerageOperation(ticker: "AAPL")]);
      final item = buildImportItem(operation: note.operations.single, ticker: "AAPL", type: buildInvestmentType(name: "default_type_account.international"));

      // Act
      await useCase.importNote(plan(note, [item], account: account));

      // Assert
      final batch = savedBatch();
      expect(batch.newAssets.single.coinAcronym, "USD");
      expect(batch.releases.single.coin, usd);
      expect(batch.releases.single.description, "AAPL · Avenue Securities");
      // The ticker came from the note: nothing new to remember.
      verify(() => repo.saveTickers({})).called(1);
    } );

    test( 'should discard the cached summary of a past month before saving', () async {
      // Act
      await useCase.importNote(plan(buildBrokerageNote(tradeDate: DateTime(2026, 9, 30)), [buildImportItem()]));

      // Assert
      verify(() => summaryRepo.deleteMonth("2026-09")).called(1);
    } );

    test( 'should truncate a long description', () async {
      // Act
      await useCase.importNote(plan(buildBrokerageNote(brokerName: "B" * 120), [buildImportItem()]));

      // Assert
      expect(savedBatch().releases.single.description, hasLength(100));
    } );

    test( 'should not remember the tickers when the import fails', () async {
      // Arrange
      when(() => repo.importNote(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.brokerage_note_duplicated")));

      // Act
      final result = await useCase.importNote(plan(buildBrokerageNote(), [buildImportItem()]));

      // Assert
      expect(result.getLeft().toNullable()?.message, "toast.error.brokerage_note_duplicated");
      verifyNever(() => repo.saveTickers(any()));
    } );

    test( 'should refuse a note with unsupported operations, unbalanced or too large', () async {
      final unsupported = buildBrokerageNote(operations: [buildBrokerageOperation(market: BrokerageMarketEnum.unsupported)]);
      await expectRefused(plan(unsupported, [buildImportItem()]), "toast.error.brokerage_note_unsupported");

      await expectRefused(plan(buildBrokerageNote(netAmount: 0), [buildImportItem()]), "toast.error.brokerage_note_unbalanced");

      final operations = List.generate(BrokerageNoteUseCase.maxOperations + 1, ( _ ) => buildBrokerageOperation());
      final large = buildBrokerageNote(operations: operations);
      await expectRefused(plan(large, [for ( final operation in operations ) buildImportItem(operation: operation)]), "toast.error.brokerage_note_too_large");

      await expectRefused(plan(buildBrokerageNote(), const []), "toast.error.brokerage_note_too_large");
    } );

    test( 'should refuse an invalid settlement account or father', () async {
      const key = "validations.required.brokerage_settlement_account";
      final note = buildBrokerageNote();
      final items = [buildImportItem()];

      await expectRefused(BrokerageImportPlan(note: note, items: items), key);
      await expectRefused(plan(note, items, account: buildAccount(isInvestmentAccount: true)), key);
      await expectRefused(plan(note, items, account: buildAccount(isBlocked: true)), key);
      await expectRefused(plan(note, items, account: buildAccount(coin: usd)), key);

      await expectRefused(plan(note, items, father: buildAccount(father: "other")), "validations.invalid.brokerage_father");
      await expectRefused(plan(note, items, father: buildAccount(isBlocked: true)), "validations.invalid.brokerage_father");
    } );

    test( 'should refuse an operation without ticker or type', () async {
      final note = buildBrokerageNote();

      await expectRefused(plan(note, [buildImportItem(ticker: " ")]), "validations.invalid.brokerage_ticker");
      await expectRefused(plan(note, [buildImportItem(withType: false)]), "validations.required.brokerage_asset_type");
    } );

    test( 'should refuse a sale above the position, including a sale of a new asset', () async {
      const key = "toast.error.brokerage_note_position";
      final sale = buildBrokerageOperation(operation: InvestmentOperationEnum.sell, quantity: 20);
      final note = buildBrokerageNote(operations: [sale]);

      await expectRefused(plan(note, [buildImportItem(operation: sale).copyWith(asset: buildAsset())]), key);
      await expectRefused(plan(note, [buildImportItem(operation: sale)]), key);
    } );

    test( 'should refuse a sale whose fees are above its value', () async {
      // Arrange: sale of 0,50 with 1,00 of fees.
      final sale = buildBrokerageOperation(operation: InvestmentOperationEnum.sell, quantity: 1, grossAmount: 50);
      final note = buildBrokerageNote(operations: [sale]);

      // Act / Assert
      await expectRefused(plan(note, [buildImportItem(operation: sale).copyWith(asset: buildAsset())]), "toast.error.brokerage_note_position");
    } );
  } );

  group( 'BrokerageNoteUseCase.validateItem', () {
    test( 'should accept an active investment asset in the currency of the note', () {
      expect(useCase.validateItem(buildImportItem().copyWith(asset: buildAsset()), "BRL"), isNull);
      expect(useCase.validateItem(buildImportItem(), "BRL"), isNull);
    } );

    test( 'should refuse an asset that cannot receive the operation', () {
      const key = "validations.invalid.brokerage_asset";
      expect(useCase.validateItem(buildImportItem().copyWith(asset: buildAccount()), "BRL"), key);
      expect(useCase.validateItem(buildImportItem().copyWith(asset: buildAsset(coin: usd)), "BRL"), key);
    } );

    test( 'should refuse a type that is not an investment or is a crypto', () {
      const key = "validations.required.brokerage_asset_type";
      expect(useCase.validateItem(buildImportItem(type: buildInvestmentType(cryptoTicker: "BTC")), "BRL"), key);
      expect(useCase.validateItem(buildImportItem(type: buildInvestmentType().copyWith(isInvestmentAccount: false)), "BRL"), key);
    } );

    test( 'should refuse an invalid ticker', () {
      expect(useCase.validateItem(buildImportItem(ticker: "PETR 4"), "BRL"), "validations.invalid.brokerage_ticker");
    } );
  } );
}
