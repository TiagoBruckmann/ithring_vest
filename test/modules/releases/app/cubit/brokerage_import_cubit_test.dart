import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_plan.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../helpers/fixtures/brokerage_fixtures.dart';
import '../../../../helpers/fixtures/coin_fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockBrokerageNoteUseCase useCase;
  late MockBrokerageImportDataLoader loader;
  late MockDocumentPicker picker;

  final bytes = Uint8List.fromList([1, 2, 3]);
  final stock = buildInvestmentType();
  final fii = buildInvestmentType(name: "default_type_account.fii");
  final types = <TypeAccountEntity>[stock, fii];

  final broker = buildAccount(id: "broker", isDefault: true);
  final savings = buildAccount(id: "savings");
  final dollars = buildAccount(id: "dollars", coin: usd);
  final vale = AccountEntity.createAccount("Vale", "R\$ 0,00", brl, stock, ticker: "VALE3", id: "vale3");
  final itausa = AccountEntity.createAccount("itsa4", "R\$ 0,00", brl, stock, id: "itsa4");
  final accounts = [broker, savings, dollars, vale, itausa];

  final petr = buildBrokerageOperation();
  final valeSale = buildBrokerageOperation(security: "VALE ON NM", ticker: "VALE3");
  final first = buildBrokerageNote(operations: [petr, valeSale]);
  final second = buildBrokerageNote(id: "13434335000160_2", number: "2", operations: [buildBrokerageOperation(ticker: "TAEE11", security: "TAESA UNT N2")]);

  setUpAll( () {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(BrokerageImportPlan(note: first, items: const []));
    registerFallbackValue(buildImportItem());
  } );

  setUp( () {
    useCase = MockBrokerageNoteUseCase();
    loader = MockBrokerageImportDataLoader();
    picker = MockDocumentPicker();

    when(picker.pickPdf).thenAnswer((_) async => bytes);
    when(() => useCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => right([first]));
    when(() => useCase.getTickers()).thenAnswer((_) async => {"PETROBRAS PN N2": "petr4"});
    when(() => useCase.validateItem(any(), any())).thenReturn(null);
    when(() => loader.load(forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async => (accounts: accounts, types: types, failureMessage: null));
  } );

  BrokerageImportCubit build() => BrokerageImportCubit(useCase, loader, picker);

  /// Cubit already in the review of [notes].
  Future<BrokerageImportCubit> reviewing( [List<BrokerageNoteEntity>? notes] ) async {
    when(() => useCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => right(notes ?? [first]));
    final cubit = build();
    await cubit.pickFile();
    return cubit;
  }

  BrokerageImportReviewState review( BrokerageImportCubit cubit ) => cubit.state as BrokerageImportReviewState;

  group( 'BrokerageImportCubit.pickFile', () {
    blocTest<BrokerageImportCubit, BrokerageImportState>(
      'should do nothing when the user cancels the choice of the file',
      build: () {
        when(picker.pickPdf).thenAnswer((_) async => null);
        return build();
      },
      act: ( cubit ) => cubit.pickFile(),
      expect: () => <BrokerageImportState>[],
    );

    test( 'should review the first note with the tickers, assets, types and settlement account', () async {
      // Act
      final cubit = await reviewing();

      // Assert
      final state = review(cubit);
      expect(state.index, 0);
      expect(state.accounts, accounts);
      expect(state.types, types);
      // The default account in the currency of the note.
      expect(state.settlementAccount, broker);
      expect(state.settlementOptions, [broker, savings]);
      expect(state.fatherOptions, [broker, savings, dollars]);
      // Ticker from the memory and the type suggested by it.
      expect(state.items.first.ticker, "petr4");
      expect(state.items.first.asset, isNull);
      expect(state.items.first.type, stock);
      // Ticker from the note and its existing asset.
      expect(state.items.last.asset, vale);
      expect(state.fees, [50, 50]);
      expect(state.hasNextNote, isFalse);
      verify(() => useCase.readNotes(bytes)).called(1);
    } );

    blocTest<BrokerageImportCubit, BrokerageImportState>(
      'should go back to the choice of the file when the note cannot be read',
      build: () {
        when(() => useCase.readNotes(any(), password: any(named: "password"))).thenAnswer((_) async => left(InvalidResponseFailure("toast.error.brokerage_note_unreadable")));
        return build();
      },
      act: ( cubit ) => cubit.pickFile(),
      expect: () => [
        const BrokerageImportLoadingState(),
        const BrokerageImportMessageState(message: "toast.error.brokerage_note_unreadable", id: 0),
        const BrokerageImportInitialState(),
      ],
    );

    blocTest<BrokerageImportCubit, BrokerageImportState>(
      'should go back to the choice of the file when the accounts cannot be loaded',
      build: () {
        when(() => loader.load(forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async => (accounts: <AccountEntity>[], types: <TypeAccountEntity>[], failureMessage: "toast.error.general"));
        return build();
      },
      act: ( cubit ) => cubit.pickFile(),
      expect: () => [
        const BrokerageImportLoadingState(),
        const BrokerageImportMessageState(message: "toast.error.general", id: 0),
        const BrokerageImportInitialState(),
      ],
    );

    test( 'should leave the settlement account empty when there is no single or default option', () async {
      // Arrange: two accounts in the currency of the note, none of them the default.
      when(() => loader.load(forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async => (accounts: [savings, buildAccount(id: "other")], types: types, failureMessage: null));

      // Act / Assert
      expect(review(await reviewing()).settlementAccount, isNull);

      when(() => loader.load(forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async => (accounts: [savings], types: types, failureMessage: null));
      expect(review(await reviewing()).settlementAccount, savings);
    } );
  } );

  group( 'BrokerageImportCubit password', () {
    blocTest<BrokerageImportCubit, BrokerageImportState>(
      'should ask the password, tell a wrong one and review the note with the right one',
      build: () {
        when(() => useCase.readNotes(any())).thenAnswer((_) async => left(InvalidResponseFailure(BrokerageImportCubit.passwordKey)));
        when(() => useCase.readNotes(any(), password: "wrong")).thenAnswer((_) async => left(InvalidResponseFailure(BrokerageImportCubit.passwordKey)));
        when(() => useCase.readNotes(any(), password: "123")).thenAnswer((_) async => right([first]));
        return build();
      },
      act: ( cubit ) async {
        await cubit.pickFile();
        await cubit.submitPassword("wrong");
        await cubit.submitPassword("123");
      },
      expect: () => [
        const BrokerageImportLoadingState(),
        const BrokerageImportPasswordState(),
        const BrokerageImportLoadingState(),
        const BrokerageImportPasswordState(isWrong: true),
        const BrokerageImportLoadingState(),
        isA<BrokerageImportReviewState>(),
      ],
    );

    blocTest<BrokerageImportCubit, BrokerageImportState>(
      'should forget the file when the user chooses another one',
      build: () {
        when(() => useCase.readNotes(any())).thenAnswer((_) async => left(InvalidResponseFailure(BrokerageImportCubit.passwordKey)));
        return build();
      },
      act: ( cubit ) async {
        await cubit.pickFile();
        cubit.restart();
        await cubit.submitPassword("123");
      },
      expect: () => [
        const BrokerageImportLoadingState(),
        const BrokerageImportPasswordState(),
        const BrokerageImportInitialState(),
      ],
    );
  } );

  group( 'BrokerageImportCubit review', () {
    test( 'should match the asset of a typed ticker by ticker or by name, and suggest the type otherwise', () async {
      // Arrange
      final cubit = await reviewing();

      // Act / Assert: by name, ignoring the case.
      cubit.setTicker(0, "ITSA4");
      expect(review(cubit).items.first.asset, itausa);
      expect(review(cubit).items.first.type, isNull);

      // A new ticker: the type suggested by the suffix.
      cubit.setTicker(0, "TAEE11");
      expect(review(cubit).items.first.asset, isNull);
      expect(review(cubit).items.first.type, fii);

      // The suggestion follows the ticker while it is typed.
      cubit.setTicker(0, "XPTO3");
      expect(review(cubit).items.first.type, stock);
      cubit.setTicker(0, "XPTO34");
      expect(review(cubit).items.first.type, isNull);

      // A type chosen by the user is kept while the ticker changes.
      cubit.selectType(0, stock);
      cubit.setTicker(0, "XPTO11");
      expect(review(cubit).items.first.type, stock);

      // Without ticker there is no asset.
      cubit.setTicker(1, "");
      expect(review(cubit).items.last.asset, isNull);
    } );

    test( 'should choose the settlement account and the father of the new assets', () async {
      // Arrange
      final cubit = await reviewing();

      // Act / Assert
      cubit.selectSettlementAccount(savings);
      expect(review(cubit).settlementAccount, savings);

      cubit.selectFather(broker);
      expect(review(cubit).father, broker);

      cubit.selectFather(null);
      expect(review(cubit).father, isNull);
    } );

    test( 'should validate each operation with the use case', () async {
      // Arrange
      final cubit = await reviewing();
      when(() => useCase.validateItem(any(), "BRL")).thenReturn("validations.invalid.brokerage_ticker");

      // Act / Assert
      expect(cubit.itemError(0), "validations.invalid.brokerage_ticker");
    } );

    test( 'should ignore the review actions before a note is read', () {
      // Arrange
      final cubit = build();

      // Act
      cubit.setTicker(0, "PETR4");
      cubit.selectType(0, stock);
      cubit.selectSettlementAccount(broker);
      cubit.selectFather(broker);
      cubit.skipNote();

      // Assert
      expect(cubit.state, const BrokerageImportInitialState());
      expect(cubit.itemError(0), isNull);
    } );
  } );

  group( 'BrokerageImportCubit.importNote', () {
    test( 'should import the reviewed note and finish after the last one', () async {
      // Arrange
      final cubit = await reviewing();
      when(() => useCase.importNote(any())).thenAnswer((_) async => right(null));
      final states = <BrokerageImportState>[];
      final subscription = cubit.stream.listen(states.add);

      // Act
      await cubit.importNote();
      // The stream delivers the last state after the call returns.
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      // Assert
      final plan = verify(() => useCase.importNote(captureAny())).captured.single as BrokerageImportPlan;
      expect(plan.note, first);
      expect(plan.settlementAccount, broker);
      expect(plan.father, isNull);
      expect(plan.items.map((item) => item.ticker), ["petr4", "VALE3"]);
      expect(states.first, isA<BrokerageImportReviewState>().having((state) => state.isSaving, "isSaving", isTrue));
      expect(states.sublist(1), [
        const BrokerageImportMessageState(message: "toast.success.brokerage_note_imported", id: 0, isError: false),
        const BrokerageImportFinishedState(1),
      ]);
    } );

    test( 'should go to the next note with the accounts and tickers updated', () async {
      // Arrange
      final cubit = await reviewing([first, second]);
      final updatedBroker = buildAccount(id: "broker", amount: 500, isDefault: true);
      final taesa = AccountEntity.createAccount("TAEE11", "R\$ 0,00", brl, fii, ticker: "TAEE11", id: "taee11");
      when(() => useCase.importNote(any())).thenAnswer((_) async => right(null));
      when(() => loader.load(forceRefresh: true)).thenAnswer((_) async => (accounts: [updatedBroker, taesa], types: types, failureMessage: null));
      cubit.selectFather(savings);

      // Act
      await cubit.importNote();

      // Assert
      final state = review(cubit);
      expect(state.index, 1);
      expect(state.importedCount, 1);
      expect(state.isSaving, isFalse);
      expect(state.accounts, [updatedBroker, taesa]);
      // The settlement account is kept (with its new balance) and so is the father.
      expect(state.settlementAccount, updatedBroker);
      expect(state.father, savings);
      expect(state.items.single.asset, taesa);
      verify(() => useCase.getTickers()).called(2);
    } );

    test( 'should keep the review when the import fails', () async {
      // Arrange
      final cubit = await reviewing();
      when(() => useCase.importNote(any())).thenAnswer((_) async => left(GeneralFailure("toast.error.brokerage_note_duplicated")));
      final states = <BrokerageImportState>[];
      final subscription = cubit.stream.listen(states.add);

      // Act
      await cubit.importNote();
      // The stream delivers the last state after the call returns.
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      // Assert
      expect(states[1], const BrokerageImportMessageState(message: "toast.error.brokerage_note_duplicated", id: 0));
      expect(states.last, isA<BrokerageImportReviewState>().having((state) => state.isSaving, "isSaving", isFalse));
    } );

    test( 'should not import twice at the same time nor before a note is read', () async {
      // Arrange
      final cubit = await reviewing();
      when(() => useCase.importNote(any())).thenAnswer((_) async => right(null));

      // Act
      await build().importNote();
      await Future.wait([cubit.importNote(), cubit.importNote()]);

      // Assert
      verify(() => useCase.importNote(any())).called(1);
    } );

    test( 'should skip a note and finish without imports after the last one', () async {
      // Arrange
      final cubit = await reviewing([first, second]);

      // Act
      cubit.skipNote();
      final next = review(cubit);
      cubit.skipNote();

      // Assert
      expect(next.index, 1);
      expect(next.hasNextNote, isFalse);
      expect(cubit.state, const BrokerageImportFinishedState(0));
      verifyNever(() => useCase.importNote(any()));
    } );

    test( 'should not skip while saving and not emit after closed', () async {
      // Arrange
      final cubit = await reviewing([first, second]);
      when(() => useCase.importNote(any())).thenAnswer((_) async {
        cubit.skipNote();
        await cubit.close();
        return right(null);
      });

      // Act
      await cubit.importNote();

      // Assert: still the saving review of the first note.
      expect(review(cubit).index, 0);
      expect(review(cubit).isSaving, isTrue);
    } );
  } );

  group( 'BrokerageImportState', () {
    test( 'should compare by value', () {
      expect(const BrokerageImportPasswordState(isWrong: true), const BrokerageImportPasswordState(isWrong: true));
      expect(const BrokerageImportFinishedState(1), isNot(const BrokerageImportFinishedState(2)));
      expect(const BrokerageImportMessageState(message: "a", id: 1), isNot(const BrokerageImportMessageState(message: "a", id: 2)));
      final state = BrokerageImportReviewState(notes: [first], index: 0, items: const <BrokerageImportItem>[], accounts: accounts, types: types, settlementAccount: broker);
      expect(state.copyWith(clearSettlementAccount: true).settlementAccount, isNull);
      expect(state.copyWith(), state);
    } );
  } );
}
