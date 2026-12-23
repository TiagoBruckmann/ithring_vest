import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_request.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/payment_methods/payment_method_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_cubit.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_data_loader.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/domain_mocks.dart';
import '../../../../helpers/fixed_clock.dart';
import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/fixtures/domain_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/mocks.dart';
import '../../../../helpers/quote_helpers.dart';

void main() {
  late MockReleaseUseCase releaseUseCase;
  late MockAccountUseCase accountUseCase;
  late MockCardUseCase cardUseCase;
  late MockCategoryUseCase categoryUseCase;
  late MockPaymentMethodUseCase paymentMethodUseCase;
  late MockQuoteUseCase quoteUseCase;
  late MockReleaseFormDataLoader dataLoader;

  const aggregator = AccountAggregator();

  /// "Nubank" (BRL, main) with a BRL child, "Inter" (BRL) and "Avenue" (USD).
  final accounts = [
    sampleAccount(isDefault: true),
    sampleAccount(id: "savings", name: "Caixinha", father: "checking", amount: 50000),
    sampleAccount(id: "inter", name: "Inter", amount: 30000),
    sampleAccount(id: "avenue", name: "Avenue", amount: 99999, coin: usd),
  ];

  final house = buildCategory(id: "house");
  final leisure = buildCategory(id: "leisure", isEssentialExpense: false);
  final salary = buildCategory(id: "salary", isRevenue: true, isEssentialExpense: false);
  final travel = buildCategory(id: "travel", isEssentialExpense: false, coin: usd);
  final categories = [house, leisure, salary, travel];

  final card = sampleCard();
  final usdCard = sampleCard(id: "usd_card", name: "Avenue card", coin: usd);

  ReleaseFormDataLoader storesLoader() {
    final quoteMobx = QuoteMobx(quoteUseCase, FixedClock(releaseNow));
    final accountMobx = AccountMobx(accountUseCase, MockTypeAccountUseCase(), MockCoinUseCase(), aggregator, quoteMobx);
    return ReleaseFormDataLoader(
      accountMobx,
      CardMobx(cardUseCase, accountMobx),
      CategoryMobx(categoryUseCase, const FinancialHealthUseCase(), quoteMobx),
      PaymentMethodMobx(paymentMethodUseCase),
    );
  }

  setUpAll( () {
    registerFallbackValue(buildRelease());
    registerFallbackValue(sampleAccount());
    registerFallbackValue(const QuoteRequest());
    registerFallbackValue(DateTime(2026));
  } );

  setUp( () {
    Session.user = buildUser();
    releaseUseCase = MockReleaseUseCase();
    accountUseCase = MockAccountUseCase();
    cardUseCase = MockCardUseCase();
    categoryUseCase = MockCategoryUseCase();
    paymentMethodUseCase = MockPaymentMethodUseCase();
    quoteUseCase = MockQuoteUseCase();
    dataLoader = MockReleaseFormDataLoader();

    when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(aggregator.buildHierarchy(accounts)));
    when(cardUseCase.getCards).thenAnswer((_) async => right(<CardEntity>[card, usdCard, sampleCard(id: "blocked", isActive: false)]));
    when(categoryUseCase.getUserCategories).thenAnswer((_) async => right(categories));
    when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[...samplePaymentMethods]));
    when(() => categoryUseCase.currentMonthKey).thenReturn(ReleaseEntity.monthKeyOf(releaseNow));
    // Fresh stores on every load: the form reads the use cases as if nothing were in memory.
    when(dataLoader.load).thenAnswer((_) => storesLoader().load());
    when(() => releaseUseCase.createRelease(any(), asset: any(named: "asset"))).thenAnswer((invocation) async => right(invocation.positionalArguments.first as ReleaseEntity));
    when(() => quoteUseCase.getQuotes(any(), now: any(named: 'now'))).thenAnswer((_) async => left(UnauthorizedFailure("toast.error.quote_unavailable")));
  } );

  tearDown( () {
    Session.user = UserEntity.empty();
  } );

  ReleaseFormCubit build() {
    return ReleaseFormCubit(releaseUseCase, dataLoader, categoryUseCase, quoteUseCase, MockInvoiceUseCase(), FixedClock(releaseNow));
  }

  Future<ReleaseFormCubit> loaded({ ReleaseTypeEnum type = ReleaseTypeEnum.expense }) async {
    final cubit = build();
    await cubit.load(type: type);
    return cubit;
  }

  ReleaseFormReadyState ready( ReleaseFormCubit cubit ) => cubit.state as ReleaseFormReadyState;

  AccountEntity account( String id ) => accounts.firstWhere((item) => item.id == id);

  /// Saves and returns the release sent to the use case.
  Future<ReleaseEntity> saved( ReleaseFormCubit cubit ) async {
    await cubit.save();
    return verify(() => releaseUseCase.createRelease(captureAny(), asset: any(named: "asset"))).captured.single as ReleaseEntity;
  }

  test( 'should never register an invoice payment', () async {
    // Arrange
    final cubit = await loaded();
    cubit.selectType(ReleaseTypeEnum.cardPayment);
    expect(ready(cubit).type, ReleaseTypeEnum.cardPayment);

    // Act
    await cubit.save();

    // Assert
    verifyNever(() => releaseUseCase.createRelease(any(), asset: any(named: "asset")));
    expect(ready(cubit).isSaving, isFalse);
  } );

  group( 'ReleaseFormCubit.load', () {
    test( 'should start in the initial state', () {
      expect(build().state, const ReleaseFormInitialState());
    } );

    blocTest<ReleaseFormCubit, ReleaseFormState>(
      'emits [Loading, Ready] with the main account, the first method and category and today',
      build: build,
      act: ( cubit ) => cubit.load(),
      expect: () => [
        const ReleaseFormLoadingState(),
        isA<ReleaseFormReadyState>()
          .having((state) => state.type, "type", ReleaseTypeEnum.expense)
          .having((state) => state.accounts.map((item) => item.id), "accounts", ["checking", "savings", "avenue", "inter"])
          .having((state) => state.cards, "cards", [card, usdCard])
          .having((state) => state.account?.id, "account", "checking")
          .having((state) => state.paymentMethod, "paymentMethod", pixMethod)
          .having((state) => state.category, "category", house)
          .having((state) => state.categoryOptions, "categoryOptions", [house, leisure, travel])
          .having((state) => state.date, "date", DateTime(2026, 11, 15))
          .having((state) => state.coin, "coin", brl)
          .having((state) => state.isCredit, "isCredit", isFalse)
          .having((state) => state.amountController.text, "amount", "R\$ 0,00"),
      ],
    );

    blocTest<ReleaseFormCubit, ReleaseFormState>(
      'opens in the informed tab',
      build: build,
      act: ( cubit ) => cubit.load(type: ReleaseTypeEnum.revenue),
      skip: 1,
      expect: () => [
        isA<ReleaseFormReadyState>()
          .having((state) => state.type, "type", ReleaseTypeEnum.revenue)
          .having((state) => state.category, "category", salary),
      ],
    );

    blocTest<ReleaseFormCubit, ReleaseFormState>(
      'uses the first account when there is no main account',
      setUp: () => when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right([sampleAccount(id: "inter", name: "Inter")])),
      build: build,
      act: ( cubit ) => cubit.load(),
      skip: 1,
      expect: () => [isA<ReleaseFormReadyState>().having((state) => state.account?.id, "account", "inter")],
    );

    blocTest<ReleaseFormCubit, ReleaseFormState>(
      'shows the first failure and keeps the form with what was loaded',
      setUp: () {
        when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => left(ServerFailure("toast.error.accounts_not_loaded")));
        when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      },
      build: build,
      act: ( cubit ) => cubit.load(),
      expect: () => [
        const ReleaseFormLoadingState(),
        const ReleaseFormErrorState(message: "toast.error.accounts_not_loaded", id: 0),
        isA<ReleaseFormReadyState>()
          .having((state) => state.accounts, "accounts", isEmpty)
          .having((state) => state.account, "account", isNull)
          .having((state) => state.paymentMethods, "paymentMethods", isEmpty)
          .having((state) => state.coin.acronym, "coin", "BRL")
          .having((state) => state.cards, "cards", hasLength(2)),
      ],
    );

    blocTest<ReleaseFormCubit, ReleaseFormState>(
      'falls back to BRL when neither the account nor the user have a currency',
      setUp: () {
        Session.user = UserEntity.empty();
        when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(<AccountEntity>[]));
      },
      build: build,
      act: ( cubit ) => cubit.load(),
      skip: 1,
      expect: () => [isA<ReleaseFormReadyState>().having((state) => state.coin, "coin", brl)],
    );
  } );

  group( 'ReleaseFormCubit selections', () {
    test( 'should offer the revenue categories in the revenue tab', () async {
      // Arrange
      final cubit = await loaded();

      // Act
      cubit.selectType(ReleaseTypeEnum.revenue);

      // Assert
      expect(ready(cubit).categoryOptions, [salary]);
      expect(ready(cubit).category, salary);
      expect(ready(cubit).isCredit, isFalse);
      await cubit.close();
    } );

    test( 'should pick a destination and drop the category in the transfer tab', () async {
      // Arrange
      final cubit = await loaded();

      // Act
      cubit.selectType(ReleaseTypeEnum.transfer);

      // Assert
      expect(ready(cubit).categoryOptions, isEmpty);
      expect(ready(cubit).category, isNull);
      expect(ready(cubit).destination?.id, "savings");
      expect(ready(cubit).destinationOptions.map((item) => item.id), ["savings", "avenue", "inter"]);
      expect(ready(cubit).needsDestinationAmount, isFalse);
      await cubit.close();
    } );

    test( 'should keep a valid destination and change it when it becomes the origin', () async {
      // Arrange
      final cubit = await loaded(type: ReleaseTypeEnum.transfer);
      cubit.selectDestination(account("inter"));

      // Act
      cubit.selectAccount(account("savings"));
      final kept = ready(cubit).destination?.id;
      cubit.selectAccount(account("inter"));

      // Assert
      expect(kept, "inter");
      expect(ready(cubit).destination?.id, "checking");
      await cubit.close();
    } );

    test( 'should ask the amount received when the destination is in another currency', () async {
      // Arrange
      final cubit = await loaded(type: ReleaseTypeEnum.transfer);
      final previous = ready(cubit).destinationAmountController;

      // Act
      cubit.selectDestination(account("avenue"));

      // Assert
      expect(ready(cubit).needsDestinationAmount, isTrue);
      expect(ready(cubit).destinationCoin.acronym, "USD");
      expect(ready(cubit).destinationAmountController, isNot(same(previous)));
      expect(ready(cubit).destinationAmountController.text, "\$ 0.00");
      await cubit.close();
    } );

    test( 'should charge the first active card when credit is chosen, keeping the BRL mask', () async {
      // Arrange
      final cubit = await loaded();
      final previous = ready(cubit).amountController;

      // Act
      cubit.selectPaymentMethod(creditMethod);

      // Assert
      expect(ready(cubit).isCredit, isTrue);
      expect(ready(cubit).card, card);
      expect(ready(cubit).amountController, same(previous));
      await cubit.close();
    } );

    test( 'should follow the currency of the chosen card, keeping the typed amount', () async {
      // Arrange
      final cubit = await loaded();
      cubit.selectPaymentMethod(creditMethod);
      ready(cubit).amountController.updateValue(1234.5);

      // Act
      cubit.selectCard(usdCard);

      // Assert
      expect(ready(cubit).coin.acronym, "USD");
      expect(ready(cubit).amountController.text, "\$ 1,234.50");
      // The BRL category is kept: its value is informed in BRL.
      expect(ready(cubit).category, house);
      expect(ready(cubit).needsCategoryAmount, isTrue);
      await cubit.close();
    } );

    test( 'should offer the categories of every currency and keep the selected one', () async {
      // Arrange
      final cubit = await loaded();

      // Act
      cubit.selectAccount(account("avenue"));

      // Assert
      expect(ready(cubit).coin.acronym, "USD");
      expect(ready(cubit).categoryOptions, [house, leisure, travel]);
      expect(ready(cubit).category, house);
      expect(ready(cubit).categoryCoin.acronym, "BRL");
      await cubit.close();
    } );

    test( 'should select the category', () async {
      // Arrange
      final cubit = await loaded();

      // Act
      cubit.selectCategory(leisure);

      // Assert
      expect(ready(cubit).category, leisure);
      await cubit.close();
    } );

    test( 'should ignore the selections before the form is ready', () async {
      // Arrange
      final cubit = build();

      // Act
      cubit.selectType(ReleaseTypeEnum.revenue);
      await cubit.selectDate(DateTime(2026, 11));

      // Assert
      expect(cubit.state, const ReleaseFormInitialState());
      await cubit.close();
    } );
  } );

  group( 'ReleaseFormCubit.selectDate', () {
    test( 'should change the day of the same month without reloading the categories', () async {
      // Arrange
      final cubit = await loaded();

      // Act
      await cubit.selectDate(DateTime(2026, 11, 14, 18));

      // Assert
      expect(ready(cubit).date, DateTime(2026, 11, 14));
      verify(categoryUseCase.getUserCategories).called(1);
      await cubit.close();
    } );

    test( 'should ignore a future date (scheduling is not available)', () async {
      // Arrange
      final cubit = await loaded();
      final before = ready(cubit);

      // Act
      await cubit.selectDate(DateTime(2026, 11, 16));

      // Assert
      expect(cubit.state, same(before));
      await cubit.close();
    } );

    blocTest<ReleaseFormCubit, ReleaseFormState>(
      'loads the categories of the budget month of a date in another month',
      setUp: () => when(() => categoryUseCase.getUserCategories(monthKey: "2026-10")).thenAnswer((_) async => right([leisure])),
      build: build,
      act: ( cubit ) async {
        await cubit.load();
        await cubit.selectDate(DateTime(2026, 10, 31));
      },
      skip: 2,
      expect: () => [
        isA<ReleaseFormReadyState>()
          .having((state) => state.isLoadingCategories, "isLoadingCategories", isTrue)
          .having((state) => state.date, "date", DateTime(2026, 10, 31)),
        isA<ReleaseFormReadyState>()
          .having((state) => state.isLoadingCategories, "isLoadingCategories", isFalse)
          .having((state) => state.categories, "categories", [leisure])
          .having((state) => state.category, "category", leisure),
      ],
    );

    blocTest<ReleaseFormCubit, ReleaseFormState>(
      'shows the failure and leaves the month without categories',
      setUp: () => when(() => categoryUseCase.getUserCategories(monthKey: "2026-10")).thenAnswer((_) async => left(ServerFailure("toast.error.categories_not_loaded"))),
      build: build,
      act: ( cubit ) async {
        await cubit.load();
        await cubit.selectDate(DateTime(2026, 10));
      },
      skip: 3,
      expect: () => [
        const ReleaseFormErrorState(message: "toast.error.categories_not_loaded", id: 0),
        isA<ReleaseFormReadyState>()
          .having((state) => state.categories, "categories", isEmpty)
          .having((state) => state.category, "category", isNull)
          .having((state) => state.isLoadingCategories, "isLoadingCategories", isFalse),
      ],
    );

    test( 'should drop the categories response when the cubit was closed meanwhile', () async {
      // Arrange
      when(() => categoryUseCase.getUserCategories(monthKey: "2026-10")).thenAnswer((_) async => right([leisure]));
      final cubit = await loaded();

      // Act
      final pending = cubit.selectDate(DateTime(2026, 10));
      await cubit.close();
      await pending;

      // Assert
      expect(cubit.isClosed, isTrue);
    } );
  } );

  group( 'ReleaseFormCubit validations', () {
    test( 'should validate the amount in the currency of the release', () async {
      // Arrange
      final cubit = await loaded();

      // Act / Assert
      expect(cubit.validateAmount("R\$ 0,00", brl), "validations.invalid.release_amount");
      expect(cubit.validateAmount("R\$ 10,00", brl), isNull);
      expect(cubit.validateAmount("\$ 1,000.50", usd), isNull);
      expect(cubit.validateAmount("R\$ 1.000.000.000.000,00", brl), "validations.invalid.amount_above_max");
      await cubit.close();
    } );

    test( 'should delegate the description rule to the use case', () async {
      // Arrange
      when(() => releaseUseCase.validateDescription(any())).thenReturn("validations.invalid.release_description");
      final cubit = await loaded();

      // Act / Assert
      expect(cubit.validateDescription(""), "validations.invalid.release_description");
      verify(() => releaseUseCase.validateDescription("")).called(1);
      await cubit.close();
    } );
  } );

  group( 'ReleaseFormCubit.save', () {
    test( 'should save an expense charging the account, with the current time of the day', () async {
      // Arrange
      final cubit = await loaded();
      cubit.descriptionController.text = "  Almoço  ";
      ready(cubit).amountController.updateValue(19.99);
      await cubit.selectDate(DateTime(2026, 11, 14));

      // Act
      final release = await saved(cubit);

      // Assert
      expect(release.type, ReleaseTypeEnum.expense);
      expect(release.description, "Almoço");
      expect(release.amount, 1999);
      expect(release.accountId, "checking");
      expect(release.cardId, isEmpty);
      expect(release.categoryId, "house");
      expect(release.paymentMethodId, "pix");
      expect(release.coin, brl);
      expect(release.date, DateTime(2026, 11, 14, 10, 30));
      expect(cubit.state, const ReleaseFormSuccessState("toast.success.release_created_expense"));
      await cubit.close();
    } );

    test( 'should save an expense paid with credit charging the card', () async {
      // Arrange
      final cubit = await loaded();
      cubit.selectPaymentMethod(creditMethod);
      ready(cubit).amountController.updateValue(50);

      // Act
      final release = await saved(cubit);

      // Assert
      expect(release.cardId, "card");
      expect(release.accountId, isEmpty);
      expect(release.paymentMethodId, "credit");
      expect(release.amount, 5000);
      await cubit.close();
    } );

    test( 'should save a revenue in the chosen account', () async {
      // Arrange
      final cubit = await loaded(type: ReleaseTypeEnum.revenue);
      ready(cubit).amountController.updateValue(1000);

      // Act
      final release = await saved(cubit);

      // Assert
      expect(release.type, ReleaseTypeEnum.revenue);
      expect(release.accountId, "checking");
      expect(release.categoryId, "salary");
      expect(release.paymentMethodId, isEmpty);
      expect(cubit.state, const ReleaseFormSuccessState("toast.success.release_created_revenue"));
      await cubit.close();
    } );

    test( 'should send the same amount to a destination in the same currency', () async {
      // Arrange
      final cubit = await loaded(type: ReleaseTypeEnum.transfer);
      ready(cubit).amountController.updateValue(300);

      // Act
      final release = await saved(cubit);

      // Assert
      expect(release.accountId, "checking");
      expect(release.destinationAccountId, "savings");
      expect(release.destinationAmount, 30000);
      expect(release.destinationCoin, brl);
      expect(release.categoryId, isEmpty);
      await cubit.close();
    } );

    test( 'should send the amount received to a destination in another currency', () async {
      // Arrange
      final cubit = await loaded(type: ReleaseTypeEnum.transfer);
      cubit.selectDestination(account("avenue"));
      ready(cubit).amountController.updateValue(1000);
      ready(cubit).destinationAmountController.updateValue(198.26);

      // Act
      final release = await saved(cubit);

      // Assert
      expect(release.amount, 100000);
      expect(release.destinationAmount, 19826);
      expect(release.destinationCoin?.acronym, "USD");
      await cubit.close();
    } );

    blocTest<ReleaseFormCubit, ReleaseFormState>(
      'emits [Saving, Error, Ready] when the use case refuses the release',
      setUp: () => when(() => releaseUseCase.createRelease(any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.release_category_not_found"))),
      build: build,
      act: ( cubit ) async {
        await cubit.load();
        await cubit.save();
      },
      skip: 2,
      expect: () => [
        isA<ReleaseFormReadyState>().having((state) => state.isSaving, "isSaving", isTrue),
        const ReleaseFormErrorState(message: "toast.error.release_category_not_found", id: 0),
        isA<ReleaseFormReadyState>().having((state) => state.isSaving, "isSaving", isFalse),
      ],
    );

    Future<String> missingKey( Future<void> Function( ReleaseFormCubit cubit ) arrange, { ReleaseTypeEnum type = ReleaseTypeEnum.expense } ) async {
      final cubit = await loaded(type: type);
      await arrange(cubit);
      final errors = <String>[];
      final subscription = cubit.stream.listen(( state ) {
        if ( state is ReleaseFormErrorState ) {
          errors.add(state.message);
        }
      });
      await cubit.save();
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();
      await cubit.close();
      verifyNever(() => releaseUseCase.createRelease(any()));
      return errors.single;
    }

    test( 'should point the first missing selection without calling the use case', () async {
      // Without payment methods.
      when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[]));
      expect(await missingKey(( _ ) async {}), "validations.required.release_payment_method");

      // Credit without active cards.
      when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[...samplePaymentMethods]));
      when(cardUseCase.getCards).thenAnswer((_) async => right(<CardEntity>[]));
      expect(await missingKey(( cubit ) async => cubit.selectPaymentMethod(creditMethod)), "validations.required.release_card");

      // Without categories in the month.
      when(categoryUseCase.getUserCategories).thenAnswer((_) async => right(<CategoryEntity>[]));
      expect(await missingKey(( _ ) async {}), "validations.required.release_category");
      expect(await missingKey(( _ ) async {}, type: ReleaseTypeEnum.revenue), "validations.required.release_category");

      // Without accounts.
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(<AccountEntity>[]));
      expect(await missingKey(( _ ) async {}), "validations.required.release_account");
      expect(await missingKey(( _ ) async {}, type: ReleaseTypeEnum.revenue), "validations.required.release_account");
      expect(await missingKey(( _ ) async {}, type: ReleaseTypeEnum.transfer), "validations.required.release_transfer_accounts");
    } );

    test( 'should ignore a save before the form is ready or while saving', () async {
      // Arrange
      final cubit = build();

      // Act
      await cubit.save();
      await cubit.load();
      final first = cubit.save();
      await cubit.save();
      await first;

      // Assert
      verify(() => releaseUseCase.createRelease(any())).called(1);
      await cubit.close();
    } );

    test( 'should ignore the selections while saving', () async {
      // Arrange
      final completer = Completer<Either<Failure, ReleaseEntity>>();
      when(() => releaseUseCase.createRelease(any())).thenAnswer((_) => completer.future);
      final cubit = await loaded();
      final pending = cubit.save();

      // Act
      cubit.selectType(ReleaseTypeEnum.revenue);
      await cubit.selectDate(DateTime(2026, 11));

      // Assert
      expect(ready(cubit).type, ReleaseTypeEnum.expense);
      expect(ready(cubit).isSaving, isTrue);
      completer.complete(right(buildRelease()));
      await pending;
      await cubit.close();
    } );
  } );

  group( 'ReleaseFormCubit.close', () {
    test( 'should not emit after closed', () async {
      // Arrange
      final cubit = await loaded();

      // Act
      await cubit.close();
      cubit.selectType(ReleaseTypeEnum.revenue);

      // Assert
      expect(cubit.isClosed, isTrue);
    } );
  } );

  group( 'ReleaseFormCubit category in another currency', () {
    final usdToBrl = buildRate("USD", "BRL", "5.00");

    /// Expense in the USD account ("Avenue") with the BRL category "house" selected.
    Future<ReleaseFormCubit> usdExpense({ QuoteSnapshot quotes = const QuoteSnapshot.empty() }) async {
      final cubit = build();
      await cubit.load(quotes: quotes);
      cubit.selectAccount(account("avenue"));
      await pumpEventQueue();
      return cubit;
    }

    void typeAmount( ReleaseFormCubit cubit, double value ) {
      ready(cubit).amountController.updateValue(value);
      cubit.onAmountChanged();
    }

    test( 'should not need a category amount in the same currency nor in a transfer', () async {
      // Arrange
      final cubit = await loaded();

      // Assert
      expect(ready(cubit).needsCategoryAmount, isFalse);
      expect(ready(cubit).categoryRate, isNull);

      // Act
      cubit.selectType(ReleaseTypeEnum.transfer);

      // Assert
      expect(ready(cubit).needsCategoryAmount, isFalse);
      expect(ready(cubit).categoryCoin.acronym, "BRL");
      verifyNever(() => quoteUseCase.getQuotes(any(), now: any(named: 'now')));
      await cubit.close();
    } );

    test( 'should pre-fill the converted value with the quotation of the moment', () async {
      // Arrange
      final cubit = await usdExpense(quotes: QuoteSnapshot(rates: [usdToBrl], updatedAt: quoteTime));

      // Act
      typeAmount(cubit, 10);

      // Assert
      expect(ready(cubit).categoryRate, usdToBrl);
      expect(ready(cubit).categoryAmountController.text, "R\$ 50,00");
      verifyNever(() => quoteUseCase.getQuotes(any(), now: any(named: 'now')));
      await cubit.close();
    } );

    test( 'should round the converted value half to even', () async {
      // Arrange
      final cubit = await usdExpense(quotes: QuoteSnapshot(rates: [buildRate("USD", "BRL", "2.5")]));

      // Act / Assert: 0.01 x 2.5 = 0.025 -> 0.02; 0.03 x 2.5 = 0.075 -> 0.08
      typeAmount(cubit, 0.01);
      expect(ready(cubit).categoryAmountController.text, "R\$ 0,02");

      typeAmount(cubit, 0.03);
      expect(ready(cubit).categoryAmountController.text, "R\$ 0,08");
      await cubit.close();
    } );

    test( 'should fetch a pair missing in the quotations once and use it', () async {
      // Arrange
      when(() => quoteUseCase.getQuotes(any(), now: any(named: 'now'))).thenAnswer((_) async => right(QuoteSnapshot(rates: [usdToBrl], updatedAt: quoteTime)));

      // Act
      final cubit = await usdExpense();
      typeAmount(cubit, 10);
      cubit.selectCategory(leisure);
      await pumpEventQueue();

      // Assert
      expect(ready(cubit).isLoadingRate, isFalse);
      expect(ready(cubit).categoryRate, usdToBrl);
      expect(ready(cubit).categoryAmountController.text, "R\$ 50,00");
      final request = verify(() => quoteUseCase.getQuotes(captureAny(), now: any(named: 'now'))).captured.single as QuoteRequest;
      expect(request.currencyPairs, {"USD-BRL"});
      await cubit.close();
    } );

    test( 'should pre-fill the value already typed when the fetched quotation arrives', () async {
      // Arrange
      final completer = Completer<Either<Failure, QuoteSnapshot>>();
      when(() => quoteUseCase.getQuotes(any(), now: any(named: 'now'))).thenAnswer((_) => completer.future);
      final cubit = await usdExpense();
      expect(ready(cubit).isLoadingRate, isTrue);
      typeAmount(cubit, 10);

      // Act
      completer.complete(right(QuoteSnapshot(rates: [usdToBrl])));
      await pumpEventQueue();

      // Assert
      expect(ready(cubit).isLoadingRate, isFalse);
      expect(ready(cubit).categoryAmountController.text, "R\$ 50,00");
      await cubit.close();
    } );

    test( 'should leave the value to the user when the quotation fails, without asking again', () async {
      // Act
      final cubit = await usdExpense();
      typeAmount(cubit, 10);
      cubit.selectCategory(leisure);
      await pumpEventQueue();

      // Assert
      expect(ready(cubit).categoryRate, isNull);
      expect(ready(cubit).isLoadingRate, isFalse);
      expect(ready(cubit).categoryAmountController.text, "R\$ 0,00");
      verify(() => quoteUseCase.getQuotes(any(), now: any(named: 'now'))).called(1);
      await cubit.close();
    } );

    test( 'should keep the value edited by the user until the category changes', () async {
      // Arrange
      final cubit = await usdExpense(quotes: QuoteSnapshot(rates: [usdToBrl]));
      typeAmount(cubit, 10);

      // Act
      ready(cubit).categoryAmountController.updateValue(48);
      cubit.onCategoryAmountEdited();
      cubit.onCategoryAmountEdited();
      typeAmount(cubit, 20);

      // Assert
      expect(ready(cubit).isCategoryAmountEdited, isTrue);
      expect(ready(cubit).categoryAmountController.text, "R\$ 48,00");

      // Act
      cubit.selectCategory(leisure);

      // Assert
      expect(ready(cubit).isCategoryAmountEdited, isFalse);
      expect(ready(cubit).categoryAmountController.text, "R\$ 100,00");
      await cubit.close();
    } );

    test( 'should save the value in the currency of the category', () async {
      // Arrange
      final cubit = await usdExpense(quotes: QuoteSnapshot(rates: [usdToBrl]));
      typeAmount(cubit, 10);

      // Act
      final release = await saved(cubit);

      // Assert
      expect(release.amount, 1000);
      expect(release.coin.acronym, "USD");
      expect(release.categoryAmount, 5000);
      expect(release.categoryCoin?.acronym, "BRL");
      expect(release.isCrossCurrencyCategory, isTrue);
      await cubit.close();
    } );

    test( 'should save the amount itself for a category in the same currency', () async {
      // Arrange
      final cubit = await loaded(type: ReleaseTypeEnum.revenue);
      typeAmount(cubit, 10);

      // Act
      final release = await saved(cubit);

      // Assert
      expect(release.categoryAmount, 1000);
      expect(release.categoryCoin?.acronym, "BRL");
      await cubit.close();
    } );

    test( 'should not save while the quotation is being fetched', () async {
      // Arrange
      final completer = Completer<Either<Failure, QuoteSnapshot>>();
      when(() => quoteUseCase.getQuotes(any(), now: any(named: 'now'))).thenAnswer((_) => completer.future);
      final cubit = await usdExpense();

      // Act
      await cubit.save();

      // Assert
      verifyNever(() => releaseUseCase.createRelease(any()));
      completer.complete(right(const QuoteSnapshot.empty()));
      await pumpEventQueue();
      await cubit.close();
    } );

    test( 'should ignore the fetched quotation when the form is no longer ready', () async {
      // Arrange
      final completer = Completer<Either<Failure, QuoteSnapshot>>();
      when(() => quoteUseCase.getQuotes(any(), now: any(named: 'now'))).thenAnswer((_) => completer.future);
      final cubit = await usdExpense();
      when(dataLoader.load).thenAnswer((_) => Completer<Never>().future);
      unawaited(cubit.load());

      // Act
      completer.complete(right(QuoteSnapshot(rates: [usdToBrl])));
      await pumpEventQueue();

      // Assert
      expect(cubit.state, const ReleaseFormLoadingState());
      await cubit.close();
    } );

    test( 'should validate the value in the currency of the category', () async {
      // Arrange
      final cubit = await loaded();

      // Act / Assert
      expect(cubit.validateCategoryAmount("R\$ 0,00", brl), "validations.invalid.release_category_amount");
      expect(cubit.validateCategoryAmount("R\$ 1.000.000.000.000,00", brl), "validations.invalid.amount_above_max");
      expect(cubit.validateCategoryAmount("R\$ 10,00", brl), isNull);
      await cubit.close();
    } );

    test( 'should use the user currency for a category without currency', () {
      // Act / Assert
      expect(ReleaseFormReadyState.coinOfCategory(buildCategory(coin: null)).acronym, "BRL");
      expect(ReleaseFormReadyState.coinOfCategory(travel).symbol, "\$");
    } );
  } );

  group( 'ReleaseFormState', () {
    test( 'should compare the states by their values', () {
      // Act / Assert
      expect(const ReleaseFormSuccessState("a"), const ReleaseFormSuccessState("a"));
      expect(const ReleaseFormErrorState(message: "a", id: 1), const ReleaseFormErrorState(message: "a", id: 1));
      expect(const ReleaseFormLoadingState().props, isEmpty);
    } );

    test( 'should use the account currency, the user currency or BRL', () {
      // Act / Assert
      expect(ReleaseFormReadyState.coinOfAccount(accounts.last).acronym, "USD");
      expect(ReleaseFormReadyState.coinOfAccount(AccountEntity(name: "x", typeAccount: "", amount: "", oldBalance: "", isDefault: false, isBlocked: false, isInvestmentAccount: false, qtdStock: 0, hasRate: false, hasQtdStock: false)).acronym, "BRL");
      expect(ReleaseFormReadyState.coinOfAccount(null).acronym, "BRL");
      expect(ReleaseFormReadyState.coinOfCard(usdCard).symbol, "\$");
    } );
  } );

  group( 'ReleaseFormCubit investment', () {
    /// R$ 1.000,00 in 10 PETR4 shares, child of "Nubank".
    final petr = sampleAccount(id: "petr", name: "PETR4", father: "checking", amount: 100000, isInvestmentAccount: true, qtdStock: 10, hasQtdStock: true);

    /// USD 500,00 in 2 AAPL shares.
    final aapl = sampleAccount(id: "aapl", name: "AAPL", amount: 50000, coin: usd, isInvestmentAccount: true, qtdStock: 2, hasQtdStock: true);

    /// R$ 200,00 in a fixed income asset (no quantity).
    final cdb = sampleAccount(id: "cdb", name: "CDB", amount: 20000, isInvestmentAccount: true);

    final brlToUsd = buildRate("BRL", "USD", "0.2");

    void stubAccounts( List<AccountEntity> items ) {
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(aggregator.buildHierarchy(items)));
    }

    setUp( () {
      stubAccounts([...accounts, petr, aapl, cdb]);
    } );

    void typeAmount( ReleaseFormCubit cubit, double value ) {
      ready(cubit).amountController.updateValue(value);
      cubit.onAmountChanged();
    }

    Future<ReleaseFormCubit> investment({ QuoteSnapshot quotes = const QuoteSnapshot.empty() }) async {
      final cubit = build();
      await cubit.load(type: ReleaseTypeEnum.investment, quotes: quotes);
      return cubit;
    }

    test( 'should start with a common account (the main one) and the first asset', () async {
      // Act
      final cubit = await investment();
      final state = ready(cubit);

      // Assert
      expect(state.account?.id, "checking");
      expect(state.asset?.id, "petr");
      expect(state.operation, InvestmentOperationEnum.buy);
      expect(state.accountOptions.map((item) => item.id), isNot(contains("petr")));
      expect(state.accountOptions.every((item) => !item.isInvestmentAccount), isTrue);
      expect(state.assetOptions.map((item) => item.id), ["petr", "aapl", "cdb"]);
      expect(state.hasQuantity, isTrue);
      expect(state.needsAssetAmount, isFalse);
      expect(state.assetRate, isNull);
      expect(state.conversionCoin, isNull);
      expect(state.categoryOptions, isEmpty);
      await cubit.close();
    } );

    test( 'should replace an investment account chosen as the account when the tab changes', () async {
      // Arrange
      final cubit = await loaded(type: ReleaseTypeEnum.transfer);
      cubit.selectAccount(cdb);
      expect(ready(cubit).account?.id, "cdb");

      // Act
      cubit.selectType(ReleaseTypeEnum.investment);

      // Assert
      expect(ready(cubit).account?.id, "checking");
      expect(ready(cubit).accountOptions, isNot(contains(cdb)));
      await cubit.close();
    } );

    test( 'should use the first common account when there is no main one', () async {
      // Arrange
      stubAccounts([sampleAccount(id: "inter", name: "Inter"), petr]);

      // Act
      final cubit = await investment();

      // Assert
      expect(ready(cubit).account?.id, "inter");
      await cubit.close();
    } );

    test( 'should save a purchase with the typed quantity and send the asset to be validated', () async {
      // Arrange
      final cubit = await investment();
      typeAmount(cubit, 550);
      cubit.quantityController.text = "5,5";
      cubit.descriptionController.text = "Aporte mensal";

      // Act
      await cubit.save();
      final captured = verify(() => releaseUseCase.createRelease(captureAny(), asset: captureAny(named: "asset"))).captured;
      final release = captured.first as ReleaseEntity;

      // Assert
      expect(release.type, ReleaseTypeEnum.investment);
      expect(release.operation, InvestmentOperationEnum.buy);
      expect(release.accountId, "checking");
      expect(release.assetAccountId, "petr");
      expect(release.amount, 55000);
      expect(release.assetAmount, 55000);
      expect(release.assetCoin?.acronym, "BRL");
      expect(release.quantity, 5.5);
      expect(release.description, "Aporte mensal");
      final asset = captured.last as AccountEntity?;
      expect(asset?.id, "petr");
      expect(cubit.state, const ReleaseFormSuccessState("toast.success.release_created_investment"));
      await cubit.close();
    } );

    test( 'should save a sale of an asset without quantity with no quantity', () async {
      // Arrange
      final cubit = await investment();
      cubit.selectAsset(cdb);
      cubit.selectOperation(InvestmentOperationEnum.sell);
      cubit.quantityController.text = "3";
      typeAmount(cubit, 100);
      expect(ready(cubit).hasQuantity, isFalse);

      // Act
      final release = await saved(cubit);

      // Assert
      expect(release.operation, InvestmentOperationEnum.sell);
      expect(release.assetAccountId, "cdb");
      expect(release.quantity, 0);
      await cubit.close();
    } );

    test( 'should send zero when the quantity is not valid (the use case refuses it)', () async {
      // Arrange
      final cubit = await investment();
      cubit.quantityController.text = "abc";

      // Act
      final release = await saved(cubit);

      // Assert
      expect(release.quantity, 0);
      await cubit.close();
    } );

    test( 'should ask for the asset when there is none, and for the account when there is no common account', () async {
      // Arrange
      stubAccounts(accounts);
      final withoutAsset = await investment();
      stubAccounts([petr]);
      final withoutAccount = await investment();

      // Act
      await withoutAsset.save();
      final assetError = withoutAsset.state;
      await withoutAccount.save();

      // Assert
      expect(ready(withoutAsset).asset, isNull);
      expect(ready(withoutAccount).account, isNull);
      expect(withoutAccount.state, isA<ReleaseFormReadyState>());
      verifyNever(() => releaseUseCase.createRelease(any(), asset: any(named: "asset")));
      expect(assetError, isA<ReleaseFormReadyState>());
      await withoutAsset.close();
      await withoutAccount.close();
    } );

    blocTest<ReleaseFormCubit, ReleaseFormState>(
      'should show the missing asset and the missing account errors',
      build: () {
        stubAccounts(accounts);
        return build();
      },
      act: ( cubit ) async {
        await cubit.load(type: ReleaseTypeEnum.investment);
        await cubit.save();
        stubAccounts([petr]);
        await cubit.load(type: ReleaseTypeEnum.investment);
        await cubit.save();
      },
      expect: () => [
        const ReleaseFormLoadingState(),
        isA<ReleaseFormReadyState>(),
        isA<ReleaseFormErrorState>().having((state) => state.message, "message", "validations.required.release_asset"),
        isA<ReleaseFormReadyState>(),
        const ReleaseFormLoadingState(),
        isA<ReleaseFormReadyState>(),
        isA<ReleaseFormErrorState>().having((state) => state.message, "message", "validations.required.release_account"),
        isA<ReleaseFormReadyState>(),
      ],
    );

    test( 'should pre-fill the value of an asset in another currency with the quotation of the moment', () async {
      // Arrange
      final cubit = await investment(quotes: QuoteSnapshot(rates: [brlToUsd]));

      // Act
      cubit.selectAsset(aapl);
      typeAmount(cubit, 500);

      // Assert
      final state = ready(cubit);
      expect(state.needsAssetAmount, isTrue);
      expect(state.assetRate, brlToUsd);
      expect(state.conversionCoin?.acronym, "USD");
      expect(state.assetAmountController.text, "\$ 100.00");
      await cubit.close();
    } );

    test( 'should keep the value edited by the user and reset it when the asset changes', () async {
      // Arrange
      final cubit = await investment(quotes: QuoteSnapshot(rates: [brlToUsd]));
      cubit.selectAsset(aapl);
      typeAmount(cubit, 500);

      // Act
      ready(cubit).assetAmountController.updateValue(95);
      cubit.onAssetAmountEdited();
      cubit.onAssetAmountEdited();
      typeAmount(cubit, 600);

      // Assert
      expect(ready(cubit).isAssetAmountEdited, isTrue);
      expect(ready(cubit).assetAmountController.text, "\$ 95.00");

      // Act: another asset and back: the conversion restarts.
      cubit.selectAsset(petr);
      expect(ready(cubit).isAssetAmountEdited, isFalse);
      cubit.selectAsset(aapl);

      // Assert
      // R$ 600,00 x 0.2 = USD 120,00.
      expect(ready(cubit).assetAmountController.text, "\$ 120.00");
      await cubit.close();
    } );

    test( 'should save the value edited in the currency of the asset', () async {
      // Arrange
      final cubit = await investment(quotes: QuoteSnapshot(rates: [brlToUsd]));
      cubit.selectAsset(aapl);
      typeAmount(cubit, 500);
      ready(cubit).assetAmountController.updateValue(95);
      cubit.onAssetAmountEdited();

      // Act
      final release = await saved(cubit);

      // Assert
      expect(release.amount, 50000);
      expect(release.assetAmount, 9500);
      expect(release.assetCoin?.acronym, "USD");
      await cubit.close();
    } );

    test( 'should fetch the pair of an asset in another currency once and use it', () async {
      // Arrange
      when(() => quoteUseCase.getQuotes(any(), now: any(named: 'now'))).thenAnswer((_) async => right(QuoteSnapshot(rates: [brlToUsd])));
      final cubit = await investment();

      // Act
      typeAmount(cubit, 500);
      cubit.selectAsset(aapl);
      await pumpEventQueue();
      cubit.selectAsset(petr);
      cubit.selectAsset(aapl);
      await pumpEventQueue();

      // Assert
      expect(ready(cubit).isLoadingRate, isFalse);
      expect(ready(cubit).assetAmountController.text, "\$ 100.00");
      final request = verify(() => quoteUseCase.getQuotes(captureAny(), now: any(named: 'now'))).captured.single as QuoteRequest;
      expect(request.currencyPairs, {"BRL-USD"});
      await cubit.close();
    } );

    test( 'should leave the value of the asset to the user without quotation', () async {
      // Arrange
      final cubit = await investment();

      // Act
      cubit.selectAsset(aapl);
      typeAmount(cubit, 500);
      await pumpEventQueue();

      // Assert
      expect(ready(cubit).assetRate, isNull);
      expect(ready(cubit).assetAmountController.text, "\$ 0.00");
      await cubit.close();
    } );

    test( 'should validate the quantity and the value in the currency of the asset', () async {
      // Arrange
      final cubit = await investment();

      // Act / Assert
      expect(cubit.validateQuantity("0,5"), isNull);
      expect(cubit.validateQuantity("0"), "validations.invalid.release_quantity");
      expect(cubit.validateQuantity("1,123456789"), "validations.invalid.release_quantity");
      expect(cubit.validateAssetAmount("\$ 0.00", usd), "validations.invalid.release_asset_amount");
      expect(cubit.validateAssetAmount("\$ 1,000,000,000,000.00", usd), "validations.invalid.amount_above_max");
      expect(cubit.validateAssetAmount("\$ 10.00", usd), isNull);
      await cubit.close();
    } );

    test( 'should offer every account outside an investment', () async {
      // Arrange
      final cubit = await loaded();

      // Assert
      expect(ready(cubit).accountOptions, ready(cubit).accounts);
      expect(ready(cubit).accountOptions.map((item) => item.id), contains("petr"));
      expect(ready(cubit).hasQuantity, isFalse);
      await cubit.close();
    } );

    test( 'should ignore the asset edit outside the ready state', () {
      // Arrange
      final cubit = build();

      // Act
      cubit.onAssetAmountEdited();

      // Assert
      expect(cubit.state, const ReleaseFormInitialState());
    } );
  } );

}
