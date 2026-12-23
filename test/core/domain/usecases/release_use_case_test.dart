import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixed_clock.dart';
import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockReleaseRepo repo;
  late MockMonthlySummaryRepo summaryRepo;
  late ReleaseUseCase useCase;

  setUpAll( () {
    registerFallbackValue(buildRelease());
  } );

  setUp( () {
    repo = MockReleaseRepo();
    summaryRepo = MockMonthlySummaryRepo();
    useCase = ReleaseUseCase(repo, summaryRepo, FixedClock(releaseNow));
    when(() => summaryRepo.deleteMonth(any())).thenAnswer((_) async => right(null));
    when(() => repo.createRelease(any())).thenAnswer((invocation) async => right(invocation.positionalArguments.first as ReleaseEntity));
  } );

  /// Asserts that [release] is refused with [key] and never reaches the repo.
  Future<void> expectRefused( ReleaseEntity release, String key ) async {
    final result = await useCase.createRelease(release);
    expect(result.getLeft().toNullable(), isA<BusinessRuleFailure>().having((failure) => failure.message, "message", key));
    verifyNever(() => repo.createRelease(any()));
  }

  ReleaseEntity transfer({ String destinationAccountId = "avenue", int destinationAmount = 19826 }) {
    return buildRelease(
      type: ReleaseTypeEnum.transfer,
      categoryId: "",
      paymentMethodId: "",
      destinationAccountId: destinationAccountId,
      destinationAmount: destinationAmount,
      destinationCoin: usd,
    );
  }

  group( 'ReleaseUseCase.updateRelease and deleteRelease', () {
    setUp( () {
      when(() => repo.updateRelease(any(), any())).thenAnswer((_) async => right(null));
      when(() => repo.deleteRelease(any())).thenAnswer((_) async => right(null));
    } );

    void expectFailure( Either<Failure, void> result, String key ) {
      expect(result.getLeft().toNullable(), isA<BusinessRuleFailure>().having((failure) => failure.message, "message", key));
    }

    test( 'should update a valid release of the current month without touching the summaries', () async {
      final result = await useCase.updateRelease(buildRelease(), buildRelease(amount: 5000));

      expect(result.isRight(), isTrue);
      verify(() => repo.updateRelease(buildRelease(), buildRelease(amount: 5000))).called(1);
      verifyNever(() => summaryRepo.deleteMonth(any()));
    } );

    test( 'should delete the summaries of both past months, once when it is the same', () async {
      await useCase.updateRelease(buildRelease(date: DateTime(2026, 9, 5)), buildRelease(date: DateTime(2026, 10, 5)));
      verify(() => summaryRepo.deleteMonth("2026-09")).called(1);
      verify(() => summaryRepo.deleteMonth("2026-10")).called(1);

      await useCase.updateRelease(buildRelease(date: DateTime(2026, 9, 5)), buildRelease(date: DateTime(2026, 9, 6)));
      verify(() => summaryRepo.deleteMonth("2026-09")).called(1);

      await useCase.deleteRelease(buildRelease(date: DateTime(2026, 8, 5)));
      verify(() => summaryRepo.deleteMonth("2026-08")).called(1);
    } );

    test( 'should refuse another kind or id, an investment and an invoice payment', () async {
      const key = "toast.error.release_not_editable";
      expectFailure(await useCase.updateRelease(buildRelease(), transfer()), key);
      expectFailure(await useCase.updateRelease(buildRelease(), buildRelease(id: "other")), key);
      expectFailure(await useCase.updateRelease(buildInvestment(), buildInvestment()), key);
      expectFailure(await useCase.deleteRelease(buildInvestment()), key);
      expectFailure(await useCase.deleteRelease(buildRelease(type: ReleaseTypeEnum.cardPayment)), key);
      expectFailure(await useCase.createRelease(buildRelease(type: ReleaseTypeEnum.cardPayment)), key);
      verifyNever(() => repo.updateRelease(any(), any()));
      verifyNever(() => repo.deleteRelease(any()));
    } );

    test( 'should validate the edited release', () async {
      expectFailure(await useCase.updateRelease(buildRelease(), buildRelease(amount: 0)), "validations.invalid.release_amount");
      verifyNever(() => repo.updateRelease(any(), any()));
    } );
  } );

  group( 'ReleaseUseCase.createRelease category amount', () {
    test( 'should save a release in a category of another currency with a valid amount', () async {
      // Arrange
      final release = buildRelease(amount: 1000, coin: usd, categoryAmount: 5000, categoryCoin: brl);

      // Act
      final result = await useCase.createRelease(release);

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => repo.createRelease(release)).called(1);
    } );

    test( 'should accept the maximum amount in the category currency', () async {
      final result = await useCase.createRelease(buildRelease(amount: 1000, coin: usd, categoryAmount: CoinFormatter.maxAmountInCents, categoryCoin: brl));
      expect(result.isRight(), isTrue);
    } );

    test( 'should refuse a zero, negative or above the maximum amount in another currency', () async {
      await expectRefused(buildRelease(coin: usd, categoryAmount: 0, categoryCoin: brl), "validations.invalid.release_category_amount");
      await expectRefused(buildRelease(coin: usd, categoryAmount: -1, categoryCoin: brl), "validations.invalid.release_category_amount");
      await expectRefused(buildRelease(coin: usd, categoryAmount: CoinFormatter.maxAmountInCents + 1, categoryCoin: brl), "validations.invalid.release_category_amount");
    } );

    test( 'should refuse a category amount different from the amount in the same currency', () async {
      await expectRefused(buildRelease(categoryAmount: 3400), "validations.invalid.release_category_amount");
      await expectRefused(buildRelease(type: ReleaseTypeEnum.revenue, categoryAmount: 0), "validations.invalid.release_category_amount");
    } );

    test( 'should require the currency of the category', () async {
      final release = ReleaseEntity(type: ReleaseTypeEnum.expense, description: "Almoço", amount: 3500, date: releaseNow, coin: brl, accountId: "checking", categoryId: "house", paymentMethodId: "pix", categoryAmount: 3500);
      await expectRefused(release, "validations.required.release_category");
    } );
  } );

  group( 'ReleaseUseCase.validateDescription', () {
    test( 'should accept 1 to 100 characters, ignoring the surrounding spaces', () {
      // Act / Assert
      expect(useCase.validateDescription(" a "), isNull);
      expect(useCase.validateDescription("a" * 100), isNull);
      expect(useCase.validateDescription("   "), "validations.invalid.release_description");
      expect(useCase.validateDescription("a" * 101), "validations.invalid.release_description");
    } );
  } );

  group( 'ReleaseUseCase.createRelease', () {
    test( 'should save a valid expense, revenue and transfer', () async {
      // Act
      final expense = await useCase.createRelease(buildRelease());
      final credit = await useCase.createRelease(buildRelease(accountId: "", cardId: "card"));
      final revenue = await useCase.createRelease(buildRelease(type: ReleaseTypeEnum.revenue, paymentMethodId: ""));
      final transferResult = await useCase.createRelease(transfer());

      // Assert
      expect([expense, credit, revenue, transferResult].every((result) => result.isRight()), isTrue);
      verify(() => repo.createRelease(any())).called(4);
    } );

    test( 'should accept the maximum amount and a past date', () async {
      // Act
      final result = await useCase.createRelease(buildRelease(amount: CoinFormatter.maxAmountInCents, date: DateTime(2025)));

      // Assert
      expect(result.isRight(), isTrue);
    } );

    test( 'should accept a later time of today', () async {
      // Act
      final result = await useCase.createRelease(buildRelease(date: DateTime(2026, 11, 15, 23, 59)));

      // Assert
      expect(result.isRight(), isTrue);
    } );

    test( 'should refuse an invalid description', () async {
      await expectRefused(buildRelease(description: " "), "validations.invalid.release_description");
    } );

    test( 'should refuse a zero, negative or above the maximum amount', () async {
      await expectRefused(buildRelease(amount: 0), "validations.invalid.release_amount");
      await expectRefused(buildRelease(amount: -1), "validations.invalid.release_amount");
      await expectRefused(buildRelease(amount: CoinFormatter.maxAmountInCents + 1), "validations.invalid.release_amount");
    } );

    test( 'should refuse a future date (scheduling is not available)', () async {
      await expectRefused(buildRelease(date: DateTime(2026, 11, 16)), "validations.invalid.release_date");
    } );

    test( 'should require the payment method, the account or card and the category of an expense', () async {
      await expectRefused(buildRelease(paymentMethodId: " "), "validations.required.release_payment_method");
      await expectRefused(buildRelease(accountId: ""), "validations.required.release_account");
      await expectRefused(buildRelease(categoryId: ""), "validations.required.release_category");
    } );

    test( 'should require the account and the category of a revenue', () async {
      await expectRefused(buildRelease(type: ReleaseTypeEnum.revenue, accountId: ""), "validations.required.release_account");
      await expectRefused(buildRelease(type: ReleaseTypeEnum.revenue, categoryId: ""), "validations.required.release_category");
    } );

    test( 'should require both accounts, different, and the amount received of a transfer', () async {
      await expectRefused(transfer(destinationAccountId: ""), "validations.required.release_transfer_accounts");
      await expectRefused(transfer(destinationAccountId: "checking"), "validations.invalid.release_same_account");
      await expectRefused(transfer(destinationAmount: 0), "validations.invalid.release_destination_amount");
    } );

    test( 'should return the failure of the repo', () async {
      // Arrange
      when(() => repo.createRelease(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.createRelease(buildRelease());

      // Assert
      expect(result.getLeft().toNullable()?.message, "toast.error.server");
    } );
  } );

  group( 'ReleaseUseCase.createRelease analysis cache', () {
    test( 'should discard the cached summary of a past month after an expense in that month', () async {
      // Act
      final result = await useCase.createRelease(buildRelease(date: DateTime(2026, 9, 30, 23, 59)));

      // Assert
      expect(result.isRight(), isTrue);
      verify(() => summaryRepo.deleteMonth("2026-09")).called(1);
    } );

    test( 'should discard the cached summary of a past month after a revenue in that month', () async {
      // Act
      await useCase.createRelease(buildRelease(type: ReleaseTypeEnum.revenue, paymentMethodId: "", date: DateTime(2025, 12)));

      // Assert
      verify(() => summaryRepo.deleteMonth("2025-12")).called(1);
    } );

    test( 'should discard the previous month for a release on its last day', () async {
      // Act
      await useCase.createRelease(buildRelease(date: DateTime(2026, 10, 31, 23, 59, 59)));

      // Assert
      verify(() => summaryRepo.deleteMonth("2026-10")).called(1);
    } );

    test( 'should keep the cache for a release in the current month (it is never cached)', () async {
      // Act
      await useCase.createRelease(buildRelease(date: DateTime(2026, 11)));

      // Assert
      verifyNever(() => summaryRepo.deleteMonth(any()));
    } );

    test( 'should keep the cache for a transfer in a past month (transfers have no category)', () async {
      // Arrange
      final pastTransfer = buildRelease(
        type: ReleaseTypeEnum.transfer,
        categoryId: "",
        paymentMethodId: "",
        destinationAccountId: "avenue",
        destinationAmount: 19826,
        destinationCoin: usd,
        date: DateTime(2026, 8, 5),
      );

      // Act
      final result = await useCase.createRelease(pastTransfer);

      // Assert
      expect(result.isRight(), isTrue);
      verifyNever(() => summaryRepo.deleteMonth(any()));
    } );

    test( 'should discard the past month before saving the release', () async {
      // Act
      await useCase.createRelease(buildRelease(date: DateTime(2026, 9)));

      // Assert
      verifyInOrder([
        () => summaryRepo.deleteMonth("2026-09"),
        () => repo.createRelease(any()),
      ]);
    } );

    test( 'should discard the past month even when the release fails (the month is only read again)', () async {
      // Arrange
      when(() => repo.createRelease(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.createRelease(buildRelease(date: DateTime(2026, 9)));

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
      verify(() => summaryRepo.deleteMonth("2026-09")).called(1);
    } );

    test( 'should keep the cache when the release is refused', () async {
      // Act
      await useCase.createRelease(buildRelease(amount: 0, date: DateTime(2026, 9)));

      // Assert
      verifyNever(() => summaryRepo.deleteMonth(any()));
    } );

    test( 'should return the saved release even when the cache can not be discarded', () async {
      // Arrange
      when(() => summaryRepo.deleteMonth(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.general")));
      final release = buildRelease(date: DateTime(2026, 9));

      // Act
      final result = await useCase.createRelease(release);

      // Assert
      expect(result.getRight().toNullable(), release);
    } );
  } );

  group( 'ReleaseUseCase.createRelease investment', () {
    /// Asserts that the investment is refused with [key] and never reaches the repo.
    Future<void> expectInvestmentRefused( ReleaseEntity release, String key, { AccountEntity? asset } ) async {
      final result = await useCase.createRelease(release, asset: asset ?? buildAsset());
      expect(result.getLeft().toNullable(), isA<BusinessRuleFailure>().having((failure) => failure.message, "message", key));
      verifyNever(() => repo.createRelease(any()));
    }

    test( 'should save a purchase and a sale within the position', () async {
      // Arrange
      final purchase = buildInvestment();
      final sale = buildInvestment(operation: InvestmentOperationEnum.sell, quantity: 10);

      // Act
      final purchaseResult = await useCase.createRelease(purchase, asset: buildAsset());
      final saleResult = await useCase.createRelease(sale, asset: buildAsset());

      // Assert
      expect(purchaseResult.getRight().toNullable(), purchase);
      expect(saleResult.getRight().toNullable(), sale);
      verify(() => repo.createRelease(any())).called(2);
    } );

    test( 'should save an investment in an asset without quantity', () async {
      // Act
      final result = await useCase.createRelease(buildInvestment(quantity: 0), asset: buildAsset(hasQuantity: false, quantity: 0));

      // Assert
      expect(result.isRight(), isTrue);
    } );

    test( 'should save an investment in an asset of another currency with its own value', () async {
      // Act
      final result = await useCase.createRelease(buildInvestment(amount: 52500, assetAmount: 10000, assetCoin: usd), asset: buildAsset(coin: usd));

      // Assert
      expect(result.isRight(), isTrue);
    } );

    test( 'should refuse an investment without the account', () async {
      // Act / Assert
      await expectInvestmentRefused(buildInvestment(accountId: " "), "validations.required.release_account");
    } );

    test( 'should refuse an investment without the asset or with another asset than the one loaded', () async {
      // Act
      final withoutAsset = await useCase.createRelease(buildInvestment());

      // Assert
      expect(withoutAsset.getLeft().toNullable()?.message, "validations.required.release_asset");
      await expectInvestmentRefused(buildInvestment(assetAccountId: ""), "validations.required.release_asset");
      await expectInvestmentRefused(buildInvestment(assetAccountId: "fii"), "validations.required.release_asset");
      await expectInvestmentRefused(
        ReleaseEntity(type: ReleaseTypeEnum.investment, description: "Aporte", amount: 100, date: releaseNow, coin: brl, accountId: "checking", assetAccountId: "stock", assetAmount: 100, quantity: 1),
        "validations.required.release_asset",
      );
    } );

    test( 'should refuse an asset that is not an active investment account', () async {
      // Act / Assert
      await expectInvestmentRefused(buildInvestment(assetAccountId: "account"), "validations.required.release_asset", asset: buildAccount(amount: 100000));
      await expectInvestmentRefused(buildInvestment(), "validations.required.release_asset", asset: buildAsset().copyWith(isBlocked: true));
    } );

    test( 'should refuse an investment paid by the asset itself', () async {
      // Act / Assert
      await expectInvestmentRefused(buildInvestment(accountId: "stock"), "validations.invalid.release_same_account");
    } );

    test( 'should refuse a value in the asset currency that does not follow the rule', () async {
      // Act / Assert
      // Same currency: the asset receives the amount itself.
      await expectInvestmentRefused(buildInvestment(assetAmount: 1), "validations.invalid.release_asset_amount");
      // Another currency: a value above zero and up to the ceiling.
      await expectInvestmentRefused(buildInvestment(assetAmount: 0, assetCoin: usd), "validations.invalid.release_asset_amount", asset: buildAsset(coin: usd));
      await expectInvestmentRefused(
        buildInvestment(assetAmount: CoinFormatter.maxAmountInCents + 1, assetCoin: usd),
        "validations.invalid.release_asset_amount",
        asset: buildAsset(coin: usd),
      );
    } );

    test( 'should refuse a missing quantity for an asset with quantity', () async {
      // Act / Assert
      await expectInvestmentRefused(buildInvestment(quantity: 0), "validations.invalid.release_quantity");
    } );

    test( 'should ask for the quantity of the asset before selling it when only the invested value is known', () async {
      // Act / Assert
      const sell = InvestmentOperationEnum.sell;
      await expectInvestmentRefused(buildInvestment(operation: sell), "validations.invalid.release_sell_without_quantity", asset: buildAsset(quantity: 0));
      // Nothing left in the asset: it is just a sale above the position.
      await expectInvestmentRefused(buildInvestment(operation: sell), "validations.invalid.release_sell_above_position", asset: buildAsset(quantity: 0, amount: 0));
    } );

    test( 'should refuse a sale above the position', () async {
      // Act / Assert
      await expectInvestmentRefused(buildInvestment(operation: InvestmentOperationEnum.sell, quantity: 11), "validations.invalid.release_sell_above_position");
      await expectInvestmentRefused(
        buildInvestment(operation: InvestmentOperationEnum.sell, amount: 100001, quantity: 0),
        "validations.invalid.release_sell_above_position",
        asset: buildAsset(hasQuantity: false),
      );
    } );

    test( 'should refuse a purchase above the ceiling of the invested value', () async {
      // Act / Assert
      await expectInvestmentRefused(
        buildInvestment(amount: CoinFormatter.maxAmountInCents),
        "validations.invalid.release_asset_amount",
        asset: buildAsset(amount: 1),
      );
    } );

    test( 'should discard the cached summary of a past month (the analysis shows the investments)', () async {
      // Act
      await useCase.createRelease(buildInvestment(date: DateTime(2026, 9, 10)), asset: buildAsset());

      // Assert
      verify(() => summaryRepo.deleteMonth("2026-09")).called(1);
    } );
  } );

  group( 'ReleaseUseCase.getLastReleases', () {
    test( 'should ask the repo for the dashboard limit', () async {
      // Arrange
      when(() => repo.getLastReleases(any())).thenAnswer((_) async => right([buildRelease()]));

      // Act
      final result = await useCase.getLastReleases();

      // Assert
      expect(result.getRight().toNullable(), [buildRelease()]);
      verify(() => repo.getLastReleases(ReleaseUseCase.lastReleasesLimit)).called(1);
    } );
  } );

  group( 'ReleaseUseCase.getMonthReleases', () {
    test( 'should ask the repo for a page of 15 of the budget month, after the informed release', () async {
      // Arrange
      final last = buildRelease(id: "last");
      when(() => repo.getMonthReleases(monthKey: any(named: "monthKey"), limit: any(named: "limit"), startAfter: any(named: "startAfter")))
        .thenAnswer((_) async => right([buildRelease()]));

      // Act
      final result = await useCase.getMonthReleases(DateTime(2026, 3, 20), after: last);

      // Assert
      expect(result.getRight().toNullable(), [buildRelease()]);
      expect(ReleaseUseCase.pageSize, 15);
      verify(() => repo.getMonthReleases(monthKey: "2026-03", limit: 15, startAfter: last)).called(1);
    } );

    test( 'should ask the first page without a cursor', () async {
      // Arrange
      when(() => repo.getMonthReleases(monthKey: any(named: "monthKey"), limit: any(named: "limit"), startAfter: any(named: "startAfter")))
        .thenAnswer((_) async => right(const []));

      // Act
      await useCase.getMonthReleases(DateTime(2026, 11));

      // Assert
      verify(() => repo.getMonthReleases(monthKey: "2026-11", limit: 15)).called(1);
    } );
  } );
}
