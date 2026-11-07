import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/enums/step_missing_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/account_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/domain_fixtures.dart';
import '../../../helpers/fixtures/user_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockAccountRepo repo;
  late MockCardRepo cardRepo;
  late AccountUseCase useCase;

  setUpAll( () {
    registerFallbackValue(buildAccount());
  } );

  setUp( () {
    repo = MockAccountRepo();
    cardRepo = MockCardRepo();
    useCase = AccountUseCase(repo, cardRepo, const AccountAggregator());
  } );

  CardEntity cardLinkedTo( String accountId ) {
    return CardEntity(
      id: "card",
      name: "Card",
      accountId: accountId,
      coinAcronym: "BRL",
      coinSymbol: "R\$",
      thousandSeparator: ".",
      decimalSeparator: ",",
      instatementAmount: "R\$ 0,00",
      valueLimit: "R\$ 1.000,00",
      valueSpent: "R\$ 0,00",
      percentage: "0.00%",
      closedDate: 3,
      dueDate: 10,
      decimalPlaces: 2,
    );
  }

  group( 'AccountUseCase.deleteUserAccount', () {
    test( 'should block the deletion when the account has balance', () async {
      final result = await useCase.deleteUserAccount(buildAccount(amount: 1));

      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.account_with_balance"));
      verifyNever(() => repo.deleteUserAccount(any()));
    } );

    test( 'should block the deletion when the account has children', () async {
      final father = buildAccount(id: "father").copyWith(accountsChildren: [buildAccount(id: "child", father: "father")]);

      final result = await useCase.deleteUserAccount(father);

      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.account_with_children"));
    } );

    test( 'should block the deletion when a credit card is linked to the account', () async {
      when(() => cardRepo.getCards()).thenAnswer((_) async => right([cardLinkedTo("account")]));

      final result = await useCase.deleteUserAccount(buildAccount());

      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.account_with_cards"));
      verifyNever(() => repo.deleteUserAccount(any()));
    } );

    test( 'should return the cards failure without deleting', () async {
      when(() => cardRepo.getCards()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      final result = await useCase.deleteUserAccount(buildAccount());

      expect(result.getLeft().toNullable(), isA<ServerFailure>());
      verifyNever(() => repo.deleteUserAccount(any()));
    } );

    test( 'should delete an account without balance, children or cards', () async {
      when(() => cardRepo.getCards()).thenAnswer((_) async => right([cardLinkedTo("other")]));
      when(() => repo.deleteUserAccount("account")).thenAnswer((_) async => right(null));

      final result = await useCase.deleteUserAccount(buildAccount());

      expect(result.isRight(), isTrue);
      verify(() => repo.deleteUserAccount("account")).called(1);
    } );
  } );

  group( 'AccountUseCase.createUserAccount', () {
    test( 'should advance the register step in the same write when the user is in the accounts step', () async {
      final user = buildUser(stepMissing: StepMissingEnum.accounts.name, isRegisterFinished: false);
      when(() => repo.createUserAccount(any(), userStatus: any(named: "userStatus"))).thenAnswer((invocation) async => right(buildAccount()));

      await useCase.createUserAccount(buildAccount(), user: user);

      final status = verify(() => repo.createUserAccount(any(), userStatus: captureAny(named: "userStatus"))).captured.single as Map<String, dynamic>;
      expect(status["step_missing"], StepMissingEnum.creditCard.name);
    } );

    test( 'should not touch the user status outside the register', () async {
      when(() => repo.createUserAccount(any(), userStatus: any(named: "userStatus"))).thenAnswer((invocation) async => right(buildAccount()));

      await useCase.createUserAccount(buildAccount(), user: buildUser());

      final status = verify(() => repo.createUserAccount(any(), userStatus: captureAny(named: "userStatus"))).captured.single;
      expect(status, isNull);
    } );
  } );

  group( 'AccountUseCase.getUserAccounts', () {
    test( 'should return the accounts organized as a hierarchy', () async {
      when(() => repo.getUserAccounts(false)).thenAnswer((_) async => right([
        buildAccount(id: "father", amount: 100),
        buildAccount(id: "child", father: "father", amount: 50),
      ]));

      final result = await useCase.getUserAccounts();

      final accounts = result.getOrElse((_) => <AccountEntity>[]);
      expect(accounts.single.totalAmount, 150);
    } );

    test( 'should forward the blocked filter and the repo failure', () async {
      // Arrange
      when(() => repo.getUserAccounts(true)).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.getUserAccounts(isBlockedFilter: true);

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );

  group( 'AccountUseCase.updateUserAccount', () {
    void stubUpdate( Either<Failure, void> response ) {
      when(() => repo.updateUserAccount(any(), childrenToBlock: any(named: "childrenToBlock"), cardsToBlock: any(named: "cardsToBlock"))).thenAnswer((_) async => response);
    }

    ({List<Map<String, dynamic>> children, List<Map<String, dynamic>> cards}) capturedToBlock() {
      final captured = verify(() => repo.updateUserAccount(
        any(),
        childrenToBlock: captureAny(named: "childrenToBlock"),
        cardsToBlock: captureAny(named: "cardsToBlock"),
      )).captured;
      return (
        children: captured.first as List<Map<String, dynamic>>,
        cards: captured.last as List<Map<String, dynamic>>,
      );
    }

    List<Map<String, dynamic>> capturedCardsToBlock() => capturedToBlock().cards;

    test( 'should block an account that is its own father', () async {
      // Arrange
      final account = buildAccount(id: "main", father: " main ");

      // Act
      final result = await useCase.updateUserAccount(account);

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.account_father_itself"));
      verifyNever(() => repo.updateUserAccount(any(), childrenToBlock: any(named: "childrenToBlock"), cardsToBlock: any(named: "cardsToBlock")));
    } );

    test( 'should update a child of another account without touching the cards', () async {
      // Arrange
      final account = buildAccount(id: "child", father: "main");
      stubUpdate(right(null));

      // Act
      final result = await useCase.updateUserAccount(account);

      // Assert
      expect(result.isRight(), isTrue);
      expect(capturedCardsToBlock(), isEmpty);
      verifyNever(() => cardRepo.getCards());
    } );

    test( 'should not treat a new account without id and father as its own father', () async {
      // Arrange
      final account = buildAccount(id: "");
      stubUpdate(left(GeneralFailure("toast.error.general")));

      // Act
      final result = await useCase.updateUserAccount(account);

      // Assert
      expect(result.getLeft().toNullable(), GeneralFailure("toast.error.general"));
    } );

    test( 'should deactivate the active children and block their cards without spending together with the father', () async {
      // Arrange
      final father = buildAccount(id: "father", isBlocked: true).copyWith(
        accountsChildren: [
          buildAccount(id: "child", father: "father", amount: 5000),
          buildAccount(id: "inactive_child", father: "father", isBlocked: true),
        ],
        investmentChildren: [buildAccount(id: "investment", father: "father")],
      );
      when(() => cardRepo.getCards()).thenAnswer((_) async => right([
        buildCard(id: "father_card", accountId: "father", valueSpent: 0),
        buildCard(id: "child_card", accountId: "child", valueSpent: 0),
        buildCard(id: "other_card", accountId: "other", valueSpent: 5000),
      ]));
      stubUpdate(right(null));

      // Act
      final result = await useCase.updateUserAccount(father);

      // Assert
      expect(result.isRight(), isTrue);
      final toBlock = capturedToBlock();
      expect(toBlock.children.map((child) => child["id"]), ["child", "investment"]);
      expect(toBlock.children.every((child) => child["is_blocked"] == true), isTrue);
      expect(toBlock.cards.map((card) => card["id"]), ["father_card", "child_card"]);
    } );

    test( 'should not deactivate the father when an active child has an active card with spending', () async {
      // Arrange
      final father = buildAccount(id: "father", isBlocked: true).copyWith(
        accountsChildren: [buildAccount(id: "child", father: "father")],
      );
      when(() => cardRepo.getCards()).thenAnswer((_) async => right([
        buildCard(id: "child_card", accountId: "child", valueSpent: 1),
      ]));

      // Act
      final result = await useCase.updateUserAccount(father);

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.account_with_card_expense"));
      verifyNever(() => repo.updateUserAccount(any(), childrenToBlock: any(named: "childrenToBlock"), cardsToBlock: any(named: "cardsToBlock")));
    } );

    test( 'should reactivate the father without reactivating its children', () async {
      // Arrange
      final father = buildAccount(id: "father").copyWith(
        accountsChildren: [buildAccount(id: "child", father: "father", isBlocked: true)],
      );
      stubUpdate(right(null));

      // Act
      final result = await useCase.updateUserAccount(father);

      // Assert
      expect(result.isRight(), isTrue);
      expect(capturedToBlock().children, isEmpty);
      verifyNever(() => cardRepo.getCards());
    } );

    test( 'should deactivate a father whose children are all inactive', () async {
      // Arrange
      final father = buildAccount(id: "father", isBlocked: true).copyWith(
        accountsChildren: [buildAccount(id: "child", father: "father", isBlocked: true)],
      );
      when(() => cardRepo.getCards()).thenAnswer((_) async => right([]));
      stubUpdate(right(null));

      // Act
      final result = await useCase.updateUserAccount(father);

      // Assert
      expect(result.isRight(), isTrue);
      expect(capturedCardsToBlock(), isEmpty);
    } );

    test( 'should not deactivate an account with an active card with spending', () async {
      // Arrange
      when(() => cardRepo.getCards()).thenAnswer((_) async => right([
        buildCard(id: "no_spent", valueSpent: 0),
        buildCard(id: "spent", valueSpent: 1),
      ]));

      // Act
      final result = await useCase.updateUserAccount(buildAccount(isBlocked: true));

      // Assert
      expect(result.getLeft().toNullable(), BusinessRuleFailure("toast.error.account_with_card_expense"));
      verifyNever(() => repo.updateUserAccount(any(), childrenToBlock: any(named: "childrenToBlock"), cardsToBlock: any(named: "cardsToBlock")));
    } );

    test( 'should deactivate the account and block only its active cards without spending', () async {
      // Arrange
      when(() => cardRepo.getCards()).thenAnswer((_) async => right([
        buildCard(id: "linked", valueSpent: 0),
        buildCard(id: "blocked_with_spent", valueSpent: 5000, isActive: false),
        buildCard(id: "other_account", accountId: "other", valueSpent: 5000),
      ]));
      stubUpdate(right(null));

      // Act
      final result = await useCase.updateUserAccount(buildAccount(isBlocked: true));

      // Assert
      expect(result.isRight(), isTrue);
      final cards = capturedCardsToBlock();
      expect(cards.map((card) => card["id"]), ["linked"]);
      expect(cards.single["is_active"], isFalse);
    } );

    test( 'should return the cards failure without deactivating', () async {
      // Arrange
      when(() => cardRepo.getCards()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final result = await useCase.updateUserAccount(buildAccount(isBlocked: true));

      // Assert
      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
      verifyNever(() => repo.updateUserAccount(any(), childrenToBlock: any(named: "childrenToBlock"), cardsToBlock: any(named: "cardsToBlock")));
    } );
  } );
}
