import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/session.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/domain_mocks.dart';
import '../../../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../../../helpers/fixtures/domain_fixtures.dart';
import '../../../../../../helpers/fixtures/modules_fixtures.dart';
import '../../../../../../helpers/fixtures/user_fixtures.dart';
import '../../../../../../helpers/mocks.dart';
import '../../../../../../helpers/quote_helpers.dart';

void main() {
  late MockCardUseCase cardUseCase;
  late MockAccountUseCase accountUseCase;
  late AccountMobx accountMobx;
  late CardMobx store;

  const aggregator = AccountAggregator();

  setUpAll( () {
    registerFallbackValue(buildCard());
    registerFallbackValue(buildUser());
  } );

  setUp( () {
    Session.user = buildUser();
    cardUseCase = MockCardUseCase();
    accountUseCase = MockAccountUseCase();
    accountMobx = AccountMobx(accountUseCase, MockTypeAccountUseCase(), MockCoinUseCase(), aggregator, buildQuoteMobx());
    store = CardMobx(cardUseCase, accountMobx);
    when(() => cardUseCase.isValidDates(any())).thenAnswer((invocation) {
      final card = invocation.positionalArguments.first as CardEntity;
      return card.closedDate < card.dueDate;
    });
  } );

  void stubAccounts( List<AccountEntity> accounts ) {
    when(() => accountUseCase.getUserAccounts()).thenAnswer((_) async => right(aggregator.buildHierarchy(accounts)));
  }

  group( 'CardMobx.getCards', () {
    test( 'should load once', () async {
      // Arrange
      when(() => cardUseCase.getCards()).thenAnswer((_) async => right([buildCard()]));

      // Act
      await store.getCards();
      await store.getCards();

      // Assert
      verify(() => cardUseCase.getCards()).called(1);
      expect(store.isLoaded, isTrue);
      expect(store.cardsList, [buildCard()]);
    } );

    test( 'should reload when forced', () async {
      // Arrange
      when(() => cardUseCase.getCards()).thenAnswer((_) async => right([buildCard()]));
      await store.getCards();

      // Act
      await store.getCards(forceRefresh: true);

      // Assert
      verify(() => cardUseCase.getCards()).called(2);
      expect(store.cardsList, hasLength(1));
    } );

    test( 'should expose the load failure without touching the list', () async {
      // Arrange
      when(() => cardUseCase.getCards()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      await store.getCards();

      // Assert
      expect(( store.loadResult as StoreFailure ).message, "toast.error.server");
      expect(store.isLoaded, isFalse);
      expect(store.cardsList, isEmpty);
    } );
  } );

  group( 'CardMobx.setCardData', () {
    test( 'should select the default account for a new card', () async {
      // Arrange
      stubAccounts([
        buildAccount(id: "other", amount: 999999),
        buildAccount(id: "main", isDefault: true),
        buildAccount(id: "child", father: "main", coin: usd),
      ]);

      // Act
      await store.setCardData();

      // Assert
      expect(store.selectedAccount.id, "main");
      expect(store.accountList.map((account) => account.id), unorderedEquals(["main", "other"]));
      expect(store.isUpdating, isFalse);
    } );

    test( 'should not select a child default account for a new card', () async {
      // Arrange
      stubAccounts([
        buildAccount(id: "main", amount: 999999),
        buildAccount(id: "child", father: "main", isDefault: true),
      ]);

      // Act
      await store.setCardData();

      // Assert
      expect(store.selectedAccount.id, "main");
      expect(store.accountList.map((account) => account.id), ["main"]);
    } );

    test( 'should keep the child account linked to the card to update', () async {
      // Arrange
      stubAccounts([
        buildAccount(id: "main", isDefault: true),
        buildAccount(id: "child", father: "main"),
      ]);

      // Act
      await store.setCardData(value: buildCard(accountId: "child"));

      // Assert
      expect(store.selectedAccount.id, "child");
      expect(store.accountList.map((account) => account.id), ["main"]);
    } );

    test( 'should select the first account for a new card when there is no default account', () async {
      // Arrange
      stubAccounts([buildAccount(id: "first", amount: 100)]);

      // Act
      await store.setCardData();

      // Assert
      expect(store.selectedAccount.id, "first");
    } );

    test( 'should keep the inactive account linked to the card to update', () async {
      // Arrange
      stubAccounts([buildAccount(id: "first", amount: 100)]);
      when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right([buildAccount(id: "inactive", isBlocked: true)]));

      // Act
      await store.setCardData(value: buildCard(accountId: "inactive", isActive: false));

      // Assert
      expect(store.selectedAccount.id, "inactive");
      expect(store.isUpdating, isTrue);
    } );

    test( 'should never link the card to another account when its account is not found', () async {
      // Arrange
      stubAccounts([buildAccount(id: "first", amount: 100)]);
      when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right([]));

      // Act
      await store.setCardData(value: buildCard(accountId: "deleted"));

      // Assert
      expect(store.selectedAccount.id, isEmpty);
    } );

    test( 'should fill the form with the card to update, in the linked account currency', () async {
      // Arrange
      stubAccounts([
        buildAccount(id: "main", isDefault: true),
        buildAccount(id: "usd", coin: usd),
      ]);
      final card = buildCard(accountId: "usd", valueLimit: 100050, closedDate: 5, dueDate: 20, isActive: false, coin: usd);

      // Act
      await store.setCardData(value: card);

      // Assert
      expect(store.selectedAccount.id, "usd");
      expect(store.card, card);
      expect(store.nameController.text, "name_card");
      expect(store.limitController.text, "\$ 1,000.50");
      expect(store.closedDate, 5);
      expect(store.dueDate, 20);
      expect(store.isCardActive, isFalse);
      expect(store.isUpdating, isTrue);
    } );

    test( 'should not load accounts nor select one without a signed user', () async {
      // Arrange
      Session.user = UserEntity.empty();

      // Act
      await store.setCardData();

      // Assert
      verifyNever(() => accountUseCase.getUserAccounts());
      expect(store.selectedAccount.id, isEmpty);
    } );
  } );

  group( 'CardMobx form fields', () {
    test( 'should offer the days 1 to 28', () {
      // Act
      final days = store.getDaysList();

      // Assert
      expect(days, hasLength(28));
      expect(days.first, 1);
      expect(days.last, 28);
    } );

    test( 'should toggle the active flag or set the informed value', () {
      // Act / Assert
      store.setIsActiveCard();
      expect(store.isCardActive, isFalse);
      store.setIsActiveCard();
      expect(store.isCardActive, isTrue);
      store.setIsActiveCard(value: false);
      expect(store.isCardActive, isFalse);
    } );

    test( 'should select the closing and due days', () {
      // Act
      store.selectClosedDate(7);
      store.selectDueDate(17);

      // Assert
      expect(store.closedDate, 7);
      expect(store.dueDate, 17);
    } );

    test( 'should keep the limit and change the mask to the account currency without decimal places', () {
      // Arrange
      store.limitController.updateValue(1000);

      // Act
      store.selectAccount(buildAccount(id: "jpy", coin: jpy));

      // Assert
      expect(store.selectedAccount.id, "jpy");
      expect(store.limitController.text, "¥ 1,000");
    } );
  } );

  group( 'CardMobx.validateAndRegisterCard', () {
    test( 'should require a linked account', () async {
      // Act
      await store.validateAndRegisterCard(false);

      // Assert
      expect(( store.result as StoreFailure ).message, "validations.required.linked_account");
      verifyNever(() => cardUseCase.createCard(any(), user: any(named: "user")));
    } );

    test( 'should not save when the closing day is not before the due day', () async {
      // Arrange
      store.selectAccount(buildAccount(id: "main"));
      store.selectClosedDate(10);
      store.selectDueDate(10);

      // Act
      await store.validateAndRegisterCard(false);

      // Assert
      expect(( store.result as StoreFailure ).message, "toast.error.invalid_dates");
      expect(store.isLoading, isFalse);
      verifyNever(() => cardUseCase.createCard(any(), user: any(named: "user")));
    } );

    test( 'should create the card in the linked account currency and reload the list', () async {
      // Arrange
      when(() => cardUseCase.createCard(any(), user: any(named: "user"))).thenAnswer((_) async => right(buildCard()));
      when(() => cardUseCase.getCards()).thenAnswer((_) async => right([buildCard()]));
      store.selectAccount(buildAccount(id: "usd", coin: usd));
      store.nameController.text = "  Black  ";
      store.limitController.updateValue(1000.5);

      // Act
      await store.validateAndRegisterCard(true);

      // Assert
      final created = verify(() => cardUseCase.createCard(captureAny(), user: Session.user)).captured.single as CardEntity;
      expect(created.id, isEmpty);
      expect(created.name, "Black");
      expect(created.accountId, "usd");
      expect(created.coinAcronym, "USD");
      expect(created.coinSymbol, "\$");
      expect(created.thousandSeparator, ",");
      expect(created.decimalSeparator, ".");
      expect(created.decimalPlaces, 2);
      expect(created.valueLimitInCents, 100050);
      expect(created.valueSpentInCents, 0);
      expect(created.closedDate, 3);
      expect(created.dueDate, 10);
      expect(created.isActive, isTrue);
      expect(( store.result as StoreSuccess ).message, "toast.success.card_created");
      expect(store.cardsList, hasLength(1));
      expect(store.selectedAccount.id, isEmpty);
      expect(store.nameController.text, isEmpty);
      expect(store.isLoading, isFalse);
    } );

    test( 'should use the user currency when the account has no currency fields', () async {
      // Arrange
      when(() => cardUseCase.createCard(any(), user: any(named: "user"))).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      store.selectAccount(AccountEntity(id: "legacy", name: "Legacy", typeAccount: "", amount: "R\$ 0,00", oldBalance: "R\$ 0,00", isDefault: false, isBlocked: false, isInvestmentAccount: false, qtdStock: 0, hasRate: false, hasQtdStock: false));

      // Act
      await store.validateAndRegisterCard(false);

      // Assert
      final created = verify(() => cardUseCase.createCard(captureAny(), user: any(named: "user"))).captured.single as CardEntity;
      expect(created.coinAcronym, "BRL");
      expect(created.coinSymbol, "R\$");
      expect(created.thousandSeparator, ".");
      expect(created.decimalSeparator, ",");
      expect(( store.result as StoreFailure ).message, "toast.error.server");
      expect(store.selectedAccount.id, "legacy");
      expect(store.isLoading, isFalse);
    } );

    test( 'should update keeping the card id and spent values', () async {
      // Arrange
      stubAccounts([buildAccount()]);
      when(() => cardUseCase.updateCard(any())).thenAnswer((_) async => right(null));
      when(() => cardUseCase.getCards()).thenAnswer((_) async => right([]));
      await store.setCardData(value: buildCard(instatementAmount: 1000));

      // Act
      await store.validateAndRegisterCard(false);

      // Assert
      final updated = verify(() => cardUseCase.updateCard(captureAny())).captured.single as CardEntity;
      expect(updated.id, "card");
      expect(updated.valueSpentInCents, 25000);
      expect(updated.instatementAmountInCents, 1000);
      expect(updated.valueLimitInCents, 100000);
      expect(( store.result as StoreSuccess ).message, "toast.success.card_updated");
      expect(store.isUpdating, isFalse);
      verifyNever(() => cardUseCase.createCard(any(), user: any(named: "user")));
    } );

    test( 'should tell the use case when the linked account is inactive', () async {
      // Arrange
      stubAccounts([buildAccount(id: "first")]);
      when(() => accountUseCase.getUserAccounts(isBlockedFilter: true)).thenAnswer((_) async => right([buildAccount(id: "inactive", isBlocked: true)]));
      when(() => cardUseCase.updateCard(any(), isAccountBlocked: true)).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.card_inactive_account")));
      await store.setCardData(value: buildCard(accountId: "inactive", isActive: false));
      store.setIsActiveCard(value: true);

      // Act
      await store.validateAndRegisterCard(false);

      // Assert
      final updated = verify(() => cardUseCase.updateCard(captureAny(), isAccountBlocked: true)).captured.single as CardEntity;
      expect(updated.isActive, isTrue);
      expect(updated.accountId, "inactive");
      expect(( store.result as StoreFailure ).message, "toast.error.card_inactive_account");
      expect(store.isUpdating, isTrue);
    } );

    test( 'should expose the update failure and keep the form', () async {
      // Arrange
      stubAccounts([buildAccount()]);
      when(() => cardUseCase.updateCard(any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.invalid_dates")));
      await store.setCardData(value: buildCard());

      // Act
      await store.validateAndRegisterCard(false);

      // Assert
      expect(( store.result as StoreFailure ).message, "toast.error.invalid_dates");
      expect(store.isUpdating, isTrue);
      expect(store.card.id, "card");
    } );
  } );

  group( 'CardMobx.deleteCard', () {
    test( 'should do nothing without a card', () async {
      // Act
      await store.deleteCard(null);

      // Assert
      verifyNever(() => cardUseCase.deleteCard(any()));
      expect(store.result, isNull);
    } );

    test( 'should delete, clear the form and reload the cards', () async {
      // Arrange
      stubAccounts([buildAccount()]);
      when(() => cardUseCase.deleteCard(any())).thenAnswer((_) async => right(null));
      when(() => cardUseCase.getCards()).thenAnswer((_) async => right([]));
      await store.setCardData(value: buildCard(valueSpent: 0));

      // Act
      await store.deleteCard(store.card);

      // Assert
      verify(() => cardUseCase.deleteCard(buildCard(valueSpent: 0))).called(1);
      verify(() => cardUseCase.getCards()).called(1);
      expect(( store.result as StoreSuccess ).message, "toast.success.card_deleted");
      expect(store.isUpdating, isFalse);
      expect(store.isLoading, isFalse);
    } );

    test( 'should expose the business rule failure and keep the form', () async {
      // Arrange
      stubAccounts([buildAccount()]);
      when(() => cardUseCase.deleteCard(any())).thenAnswer((_) async => left(BusinessRuleFailure("toast.error.card_with_expense")));
      await store.setCardData(value: buildCard());

      // Act
      await store.deleteCard(store.card);

      // Assert
      expect(( store.result as StoreFailure ).message, "toast.error.card_with_expense");
      expect(store.isUpdating, isTrue);
      expect(store.isLoading, isFalse);
      verifyNever(() => cardUseCase.getCards());
    } );
  } );

  group( 'CardMobx.reset', () {
    test( 'should clear everything kept in memory', () async {
      // Arrange
      when(() => cardUseCase.getCards()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      await store.getCards();
      store.selectClosedDate(20);
      store.setIsActiveCard(value: false);

      // Act
      store.reset();

      // Assert
      expect(store.cardsList, isEmpty);
      expect(store.isLoaded, isFalse);
      expect(store.isLoading, isFalse);
      expect(store.result, isNull);
      expect(store.loadResult, isNull);
      expect(store.closedDate, 3);
      expect(store.dueDate, 10);
      expect(store.isCardActive, isTrue);
      expect(store.card, const CardEntity.empty());
    } );
  } );

  group( 'CardMobx load in progress', () {
    test( 'should await the refresh in progress instead of returning the old cards', () async {
      // Arrange
      when(cardUseCase.getCards).thenAnswer((_) async => right([sampleCard()]));
      await store.getCards();
      final completer = Completer<Either<Failure, List<CardEntity>>>();
      when(cardUseCase.getCards).thenAnswer((_) => completer.future);
      final refresh = store.getCards(forceRefresh: true);

      // Act
      var isDone = false;
      final read = store.getCards().then((_) => isDone = true);
      await pumpEventQueue();

      // Assert
      expect(isDone, isFalse);
      completer.complete(right([sampleCard(), sampleCard(id: "other")]));
      await Future.wait([refresh, read]);
      expect(isDone, isTrue);
      expect(store.cardsList, hasLength(2));
      verify(cardUseCase.getCards).called(2);
    } );

    test( 'should forget the load in progress on reset', () async {
      // Arrange
      final completer = Completer<Either<Failure, List<CardEntity>>>();
      when(cardUseCase.getCards).thenAnswer((_) => completer.future);
      final pending = store.getCards();

      // Act
      store.reset();
      when(cardUseCase.getCards).thenAnswer((_) async => right([sampleCard()]));
      await store.getCards();

      // Assert
      verify(cardUseCase.getCards).called(2);
      completer.complete(right(<CardEntity>[]));
      await pending;
    } );
  } );
}
