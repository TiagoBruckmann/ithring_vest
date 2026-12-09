import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/payment_methods/payment_method_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_data_loader.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/domain_mocks.dart';
import '../../../../helpers/fixtures/domain_fixtures.dart';
import '../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../helpers/fixtures/release_fixtures.dart';
import '../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../helpers/mocks.dart';
import '../../../../helpers/quote_helpers.dart';

void main() {
  late MockAccountUseCase accountUseCase;
  late MockCardUseCase cardUseCase;
  late MockCategoryUseCase categoryUseCase;
  late MockPaymentMethodUseCase paymentMethodUseCase;
  late AccountMobx accountMobx;
  late CardMobx cardMobx;
  late CategoryMobx categoryMobx;
  late PaymentMethodMobx paymentMethodMobx;
  late ReleaseFormDataLoader loader;

  const aggregator = AccountAggregator();
  final currentMonth = ReleaseEntity.monthKeyOf(releaseNow);

  final accounts = [
    sampleAccount(isDefault: true),
    sampleAccount(id: "savings", name: "Caixinha", father: "checking", amount: 50000),
  ];
  final card = sampleCard();
  final house = buildCategory(id: "house");

  setUp( () {
    Session.user = buildUser();
    accountUseCase = MockAccountUseCase();
    cardUseCase = MockCardUseCase();
    categoryUseCase = MockCategoryUseCase();
    paymentMethodUseCase = MockPaymentMethodUseCase();

    when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(aggregator.buildHierarchy(accounts)));
    when(cardUseCase.getCards).thenAnswer((_) async => right(<CardEntity>[card]));
    when(categoryUseCase.getUserCategories).thenAnswer((_) async => right(<CategoryEntity>[house]));
    when(() => categoryUseCase.currentMonthKey).thenReturn(currentMonth);
    when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => right(<PaymentMethodEntity>[...samplePaymentMethods]));

    final quoteMobx = buildQuoteMobx();
    accountMobx = AccountMobx(accountUseCase, MockTypeAccountUseCase(), MockCoinUseCase(), aggregator, quoteMobx);
    cardMobx = CardMobx(cardUseCase, accountMobx);
    categoryMobx = CategoryMobx(categoryUseCase, const FinancialHealthUseCase(), quoteMobx);
    paymentMethodMobx = PaymentMethodMobx(paymentMethodUseCase);
    loader = ReleaseFormDataLoader(accountMobx, cardMobx, categoryMobx, paymentMethodMobx);
  } );

  tearDown( () {
    Session.user = UserEntity.empty();
  } );

  group( 'ReleaseFormDataLoader.load', () {
    test( 'should load what is not in memory and return the flat accounts', () async {
      // Act
      final data = await loader.load();

      // Assert
      expect(data.accounts.map((item) => item.id), ["checking", "savings"]);
      expect(data.cards, [card]);
      expect(data.categories, [house]);
      expect(data.paymentMethods, samplePaymentMethods);
      expect(data.failureMessage, isNull);
    } );

    test( 'should not read Firestore again when everything is in memory', () async {
      // Arrange
      await loader.load();

      // Act
      final data = await loader.load();

      // Assert
      verify(() => accountUseCase.getUserAccounts()).called(1);
      verify(cardUseCase.getCards).called(1);
      verify(categoryUseCase.getUserCategories).called(1);
      verify(paymentMethodUseCase.getPaymentMethods).called(1);
      expect(data.categories, [house]);
    } );

    test( 'should reload the categories when the month turned with the app open', () async {
      // Arrange
      await loader.load();
      final nextMonth = buildCategory(id: "next");
      when(() => categoryUseCase.currentMonthKey).thenReturn("2026-12");
      when(categoryUseCase.getUserCategories).thenAnswer((_) async => right(<CategoryEntity>[nextMonth]));

      // Act
      final data = await loader.load();

      // Assert
      verify(categoryUseCase.getUserCategories).called(2);
      expect(data.categories, [nextMonth]);
      expect(data.failureMessage, isNull);
    } );

    test( 'should never show the categories of the previous month when their reload fails', () async {
      // Arrange
      await loader.load();
      when(() => categoryUseCase.currentMonthKey).thenReturn("2026-12");
      when(categoryUseCase.getUserCategories).thenAnswer((_) async => left(ServerFailure("toast.error.categories_not_loaded")));

      // Act
      final data = await loader.load();

      // Assert
      expect(data.categories, isEmpty);
      expect(data.failureMessage, "toast.error.categories_not_loaded");
    } );

    test( 'should return the first failure and an empty list for each list not loaded', () async {
      // Arrange
      when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => left(ServerFailure("toast.error.accounts_not_loaded")));
      when(paymentMethodUseCase.getPaymentMethods).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final data = await loader.load();

      // Assert
      expect(data.accounts, isEmpty);
      expect(data.paymentMethods, isEmpty);
      expect(data.cards, [card]);
      expect(data.categories, [house]);
      expect(data.failureMessage, "toast.error.accounts_not_loaded");
    } );

    test( 'should use the general error when a list is not loaded without a failure', () async {
      // Arrange
      final silentStore = _SilentPaymentMethodMobx(paymentMethodUseCase);
      loader = ReleaseFormDataLoader(accountMobx, cardMobx, categoryMobx, silentStore);

      // Act
      final data = await loader.load();

      // Assert
      expect(data.paymentMethods, isEmpty);
      expect(data.failureMessage, "toast.error.general");
    } );
  } );
}

/// Store that never loads nor reports a failure (state that the real stores never reach).
class _SilentPaymentMethodMobx extends PaymentMethodMobx {
  _SilentPaymentMethodMobx( super.paymentMethodUseCase );

  @override
  Future<void> getPaymentMethods({ bool forceRefresh = false }) async {}
}
