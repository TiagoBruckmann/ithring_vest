import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/brokerage_note_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/brokerage_import_batch_model.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_batch.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/source/local/pdf_text_reader.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixtures/account_fixtures.dart';
import '../../../helpers/fixtures/brokerage_fixtures.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/data_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirebaseUtilsImpl utils;
  late MockPdfTextReader reader;
  late BrokerageNoteDataSourceImpl dataSource;

  final bytes = Uint8List.fromList([1, 2, 3]);

  Future<Map<String, dynamic>?> read( String path ) async => ( await db.doc(path).get() ).data();

  Future<void> seed( String path, Map<String, dynamic> json ) => db.doc(path).set(json);

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () async {
    db = FakeFirebaseFirestore();
    utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));
    reader = MockPdfTextReader();
    dataSource = BrokerageNoteDataSourceImpl(db, utils, reader);

    await seed("accounts/uid/uid/broker", accountJson(id: "broker", amount: 1000000));
    await seed("accounts/uid/uid/petr4", {
      ...accountJson(id: "petr4", amount: 100000),
      "is_investment_account": true,
      "has_qtd_stock": true,
      "qtd_stock": 10,
    });
  } );

  ReleaseEntity release({ String id = "r1", String asset = "petr4", InvestmentOperationEnum operation = InvestmentOperationEnum.buy, int amount = 30010, double quantity = 1 }) {
    return ReleaseEntity(
      id: id,
      type: ReleaseTypeEnum.investment,
      description: "PETR4 · Rico 1",
      amount: amount,
      date: DateTime(2026, 11, 10, 12),
      coin: brl,
      accountId: "broker",
      operation: operation,
      assetAccountId: asset,
      assetAmount: amount,
      assetCoin: brl,
      quantity: quantity,
      brokerageNoteId: "13434335000160_1",
    );
  }

  BrokerageImportBatchModel batch({ BrokerageNoteEntity? note, List<AccountEntity> newAssets = const [], List<ReleaseEntity>? releases, AccountEntity? account }) {
    final items = releases ?? [release()];
    final operations = [
      for ( final item in items )
        buildBrokerageOperation(operation: item.operation, quantity: item.quantity, grossAmount: item.amount - 10),
    ];
    return BrokerageImportBatchModel.fromEntity(BrokerageImportBatch(
      note: note ?? buildBrokerageNote(operations: operations, fees: 10 * items.length),
      settlementAccount: account ?? buildAccount(id: "broker", amount: 1000000),
      newAssets: newAssets,
      releases: items,
      items: [ for ( final operation in operations ) buildImportItem(operation: operation) ],
      fees: [ for ( final _ in items ) 10 ],
    ));
  }

  group( 'BrokerageNoteDataSourceImpl.readNotes', () {
    test( 'should read the notes of the text of the PDF', () async {
      // Arrange
      when(() => reader.readPages(bytes, password: "123")).thenAnswer((_) async => [nubankFirstPage, nubankSecondPage]);

      // Act
      final notes = await dataSource.readNotes(bytes, password: "123");

      // Assert
      expect(notes, hasLength(2));
    } );

    test( 'should ask the password of a protected PDF', () async {
      when(() => reader.readPages(bytes)).thenThrow(const PdfPasswordRequired());

      await expectLater(
        dataSource.readNotes(bytes),
        throwsA(isA<InvalidResponseExceptions>().having((error) => error.message, "message", BrokerageNoteDataSourceImpl.passwordKey)),
      );
    } );

    test( 'should refuse a file that cannot be opened or a PDF that is not a note', () async {
      const unreadable = BrokerageNoteDataSourceImpl.unreadableKey;
      final matcher = throwsA(isA<InvalidResponseExceptions>().having((error) => error.message, "message", unreadable));

      when(() => reader.readPages(bytes)).thenThrow(StateError("damaged"));
      await expectLater(dataSource.readNotes(bytes), matcher);

      when(() => reader.readPages(bytes)).thenAnswer((_) async => ["Extrato bancário"]);
      await expectLater(dataSource.readNotes(bytes), matcher);
    } );
  } );

  group( 'BrokerageNoteDataSourceImpl.importNote', () {
    test( 'should create the asset, save the releases, settle the account and save the note', () async {
      // Arrange: a new asset bought for 300,10 (fees inside) and sold in part for 150,00.
      final asset = AccountEntity.createAccount(
        "VALE3",
        "R\$ 0,00",
        brl,
        buildInvestmentType(),
        ticker: "VALE3",
        id: "vale3",
        father: "broker",
      );
      final model = batch(
        newAssets: [asset],
        releases: [
          release(asset: "vale3", quantity: 10),
          release(id: "r2", asset: "vale3", operation: InvestmentOperationEnum.sell, amount: 15000, quantity: 5),
        ],
      );

      // Act
      await dataSource.importNote(model);

      // Assert
      final created = await read("accounts/uid/uid/vale3");
      expect(created?["ticker"], "VALE3");
      expect(created?["father"], "broker");
      expect(created?["is_investment_account"], isTrue);
      // Half sold by the average price: 300,10 x 5 / 10 = 150,05 of cost left.
      expect(created?["amount"], 15005);
      expect(created?["qtd_stock"], 5);

      expect(( await read("accounts/uid/uid/broker") )?["amount"], 1000000 + model.note.netAmount);

      final purchase = await read("releases/2026-11/uid/r1");
      expect(purchase?["brokerage_note_id"], "13434335000160_1");
      expect(purchase?["is_day_trade"], isFalse);
      expect(purchase?["asset_account_id"], "vale3");
      expect(await read("releases/2026-11/uid/r2"), isNotNull);

      final note = await read("brokerage_notes/uid/uid/13434335000160_1");
      expect(note?["settlement_account_id"], "broker");
      expect(( note?["operations"] as List<dynamic> ), hasLength(2));
    } );

    test( 'should update the position of an existing asset', () async {
      // Act: purchase of 1 unit for 300,10 over 10 units with 1.000,00.
      await dataSource.importNote(batch());

      // Assert
      final asset = await read("accounts/uid/uid/petr4");
      expect(asset?["amount"], 130010);
      expect(asset?["qtd_stock"], 11);
      expect(asset?["updated_at"], isNotNull);
    } );

    test( 'should refuse a note already imported', () async {
      // Arrange
      await seed("brokerage_notes/uid/uid/13434335000160_1", {"id": "13434335000160_1"});

      // Act / Assert
      await expectLater(
        dataSource.importNote(batch()),
        throwsA(isA<GeneralException>().having((error) => error.message, "message", BrokerageNoteDataSourceImpl.duplicatedKey)),
      );
      expect(( await read("accounts/uid/uid/broker") )?["amount"], 1000000);
    } );

    test( 'should refuse a settlement account that is missing, an investment, blocked or in another currency', () async {
      final matcher = throwsA(isA<GeneralException>().having((error) => error.message, "message", BrokerageNoteDataSourceImpl.settlementAccountKey));

      await expectLater(dataSource.importNote(batch(account: buildAccount(id: "missing"))), matcher);
      await expectLater(dataSource.importNote(batch(account: buildAccount(id: "petr4"))), matcher);

      await seed("accounts/uid/uid/blocked", accountJson(id: "blocked", isBlocked: true));
      await expectLater(dataSource.importNote(batch(account: buildAccount(id: "blocked"))), matcher);

      await expectLater(dataSource.importNote(batch(account: buildAccount(id: "broker", coin: usd))), matcher);
    } );

    test( 'should refuse an existing asset that is missing or cannot receive the operation', () async {
      final matcher = throwsA(isA<GeneralException>().having((error) => error.message, "message", BrokerageNoteDataSourceImpl.assetKey));

      await expectLater(dataSource.importNote(batch(releases: [release(asset: "missing")])), matcher);
      await expectLater(dataSource.importNote(batch(releases: [release(asset: "broker")])), matcher);
    } );

    test( 'should refuse a sale above the current position', () async {
      await expectLater(
        dataSource.importNote(batch(releases: [release(operation: InvestmentOperationEnum.sell, quantity: 11)])),
        throwsA(isA<GeneralException>().having((error) => error.message, "message", BrokerageNoteDataSourceImpl.positionKey)),
      );
    } );

    test( 'should rethrow UnauthorizedException when there is no signed in user', () async {
      final unauthorized = BrokerageNoteDataSourceImpl(db, FirebaseUtilsImpl(MockFirebaseAuth()), reader);

      await expectLater(unauthorized.importNote(batch()), throwsA(isA<UnauthorizedException>()));
    } );

    test( 'should throw ServerExceptions when Firestore fails and GeneralException otherwise', () async {
      // Arrange
      final failingDb = MocktailFirestore();
      final failing = BrokerageNoteDataSourceImpl(failingDb, utils, reader);

      when(() => failingDb.runTransaction<void>(any())).thenThrow(firestoreError());
      await expectLater(failing.importNote(batch()), throwsA(isA<ServerExceptions>().having((error) => error.message, "message", "unavailable")));

      when(() => failingDb.runTransaction<void>(any())).thenThrow(firestoreError(message: null));
      await expectLater(failing.importNote(batch()), throwsA(isA<ServerExceptions>()));

      when(() => failingDb.runTransaction<void>(any())).thenThrow(StateError("boom"));
      await expectLater(failing.importNote(batch()), throwsA(isA<GeneralException>()));
    } );
  } );
}
