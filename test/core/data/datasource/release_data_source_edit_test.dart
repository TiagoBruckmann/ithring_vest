import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/datasource/release_data_source.dart';
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/invoice_model.dart';
import 'package:ithring_vest/core/data/model/release_model.dart';
import 'package:ithring_vest/core/domain/entities/invoice_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/invoice_status_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/data_mocks.dart';
import '../../../helpers/firebase_platform_mocks.dart';
import '../../../helpers/fixed_clock.dart';
import '../../../helpers/fixtures/coin_fixtures.dart';
import '../../../helpers/fixtures/data_fixtures.dart';
import '../../../helpers/fixtures/invoice_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';

/// Invoices, edition and deletion of the releases. "Now" is 15/11/2026 and the card closes on day 3
/// and is due on day 10, so the open invoice is the one of December.
void main() {
  late FakeFirebaseFirestore db;
  late FirebaseUtilsImpl utils;
  late ReleaseDataSourceImpl dataSource;

  final clock = FixedClock(releaseNow);

  Future<Map<String, dynamic>?> read( String path ) async => ( await db.doc(path).get() ).data();

  Future<void> seed( String path, Map<String, dynamic> json ) => db.doc(path).set(json);

  Future<void> seedInvoice( InvoiceEntity invoice ) => seed("invoices/uid/uid/${invoice.id}", InvoiceModel.fromEntity(invoice).toJson());

  ReleaseModel model( ReleaseEntity release ) => ReleaseModel.fromEntity(release);

  Future<int?> balance( String id ) async => ( await read("accounts/uid/uid/$id") )?["amount"] as int?;
  Future<int?> cardSpent([ String id = "card" ]) async => ( await read("cards/uid/uid/$id") )?["value_spent"] as int?;
  Future<int?> categorySpent( String id, [ String month = "2026-11" ] ) async => ( await read("categories/$month/uid/$id") )?["value_spent"] as int?;
  Future<int?> invoiceAmount( String id ) async => ( await read("invoices/uid/uid/$id") )?["amount"] as int?;

  Matcher failsWith( String key ) => throwsA(isA<GeneralException>().having((error) => error.message, "message", key));

  ReleaseEntity purchase({ int amount = 3500, String cardId = "card", String invoiceId = "", String description = "Almoço", String categoryId = "house", DateTime? date }) {
    return buildRelease(amount: amount, accountId: "", cardId: cardId, paymentMethodId: "credit", invoiceId: invoiceId, description: description, categoryId: categoryId, date: date);
  }

  setUpAll( () async {
    await setupFirebasePlatformMocks( crashlyticsCollectionEnabled: false );
  } );

  setUp( () async {
    db = FakeFirebaseFirestore();
    utils = FirebaseUtilsImpl(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: "uid")));
    dataSource = ReleaseDataSourceImpl(db, utils, clock);

    await seed("accounts/uid/uid/checking", accountJson(id: "checking"));
    await seed("accounts/uid/uid/avenue", accountJson(id: "avenue", amount: 10000));
    await seed("cards/uid/uid/card", cardJson());
    await seed("cards/uid/uid/other", cardJson(id: "other"));
    await seed("categories/2026-11/uid/house", categoryJson(id: "house", isEssentialExpense: true));
    await seed("categories/2026-11/uid/leisure", categoryJson(id: "leisure"));
    await seed("categories/2026-10/uid/house", categoryJson(id: "house", isEssentialExpense: true));
  } );

  group( 'ReleaseDataSourceImpl.createRelease invoice', () {
    test( 'should create the open invoice with the first purchase and save its id in the release', () async {
      await dataSource.createRelease(model(purchase()));

      final invoice = await read("invoices/uid/uid/card_2026-12");
      expect(invoice?["amount"], 3500);
      expect(invoice?["status"], "open");
      expect(invoice?["closing_date"], DateTime(2026, 12, 3, 12).toUtc().toIso8601String());
      expect(( await read("releases/2026-11/uid/release") )?["invoice_id"], "card_2026-12");
      expect(await cardSpent(), 28500);
    } );

    test( 'should add to the invoice that already exists', () async {
      await seedInvoice(buildInvoice(amount: 1000));
      await dataSource.createRelease(model(purchase()));
      expect(await invoiceAmount("card_2026-12"), 4500);
    } );

    test( 'should use the open invoice even for an old purchase', () async {
      await dataSource.createRelease(model(purchase(date: DateTime(2026, 10, 2))));
      expect(await invoiceAmount("card_2026-12"), 3500);
      expect(await categorySpent("house", "2026-10"), 13500);
    } );

    test( 'should go to the next invoice when the one of the month is already paid', () async {
      await seedInvoice(buildInvoice(status: InvoiceStatusEnum.paid));
      await dataSource.createRelease(model(purchase()));
      expect(await invoiceAmount("card_2026-12"), 3500);
      expect(await invoiceAmount("card_2027-01"), 3500);
      expect(( await read("releases/2026-11/uid/release") )?["invoice_id"], "card_2027-01");
    } );

    test( 'should refuse when no invoice is open or its currency is another one, writing nothing', () async {
      await seedInvoice(buildInvoice(coin: usd));
      await expectLater(dataSource.createRelease(model(purchase())), failsWith(ReleaseDataSourceImpl.invoiceUnavailableKey));

      await seedInvoice(buildInvoice(status: InvoiceStatusEnum.paid));
      await seedInvoice(buildInvoice(year: 2027, month: 1, status: InvoiceStatusEnum.paid));
      await expectLater(dataSource.createRelease(model(purchase())), failsWith(ReleaseDataSourceImpl.invoiceUnavailableKey));

      expect(await cardSpent(), 25000);
      expect(await read("releases/2026-11/uid/release"), isNull);
    } );

    test( 'should not create an invoice for an expense paid with the account', () async {
      await dataSource.createRelease(model(buildRelease()));
      expect(( await db.collection("invoices/uid/uid").get() ).docs, isEmpty);
      expect(( await read("releases/2026-11/uid/release") )?.containsKey("invoice_id"), isFalse);
    } );
  } );

  group( 'ReleaseDataSourceImpl.updateRelease', () {
    test( 'should apply only the difference and keep the creation date', () async {
      await dataSource.createRelease(model(buildRelease()));
      final createdAt = ( await read("releases/2026-11/uid/release") )?["created_at"];

      await dataSource.updateRelease(model(buildRelease()), model(buildRelease(amount: 5000, description: "Jantar")));

      expect(await balance("checking"), 145050);
      expect(await categorySpent("house"), 15000);
      final saved = await read("releases/2026-11/uid/release");
      expect(saved?["amount"], 5000);
      expect(saved?["description"], "Jantar");
      expect(saved?["created_at"], createdAt);
      expect(saved?["updated_at"], isA<String>());
    } );

    test( 'should undo the stored release, not the old copy in memory', () async {
      await dataSource.createRelease(model(buildRelease()));

      await dataSource.updateRelease(model(buildRelease(amount: 1)), model(buildRelease(amount: 5000)));

      expect(await balance("checking"), 145050);
    } );

    test( 'should move the release and the category to another month', () async {
      await dataSource.createRelease(model(buildRelease()));

      await dataSource.updateRelease(model(buildRelease()), model(buildRelease(date: DateTime(2026, 10, 31, 22))));

      expect(await read("releases/2026-11/uid/release"), isNull);
      expect(await read("releases/2026-10/uid/release"), isNotNull);
      expect(await categorySpent("house"), 10000);
      expect(await categorySpent("house", "2026-10"), 13500);
      expect(await balance("checking"), 146550);
    } );

    test( 'should change the accounts of a transfer', () async {
      final transfer = buildRelease(type: ReleaseTypeEnum.transfer, categoryId: "", paymentMethodId: "", amount: 1000, destinationAccountId: "avenue", destinationAmount: 1000, destinationCoin: brl);
      await dataSource.createRelease(model(transfer));

      final next = buildRelease(type: ReleaseTypeEnum.transfer, categoryId: "", paymentMethodId: "", amount: 300, accountId: "avenue", destinationAccountId: "checking", destinationAmount: 300, destinationCoin: brl);
      await dataSource.updateRelease(model(transfer), model(next));

      expect(await balance("checking"), 150350);
      expect(await balance("avenue"), 9700);
    } );

    test( 'should correct the open invoice and the card of a purchase', () async {
      await dataSource.createRelease(model(purchase()));

      await dataSource.updateRelease(model(purchase()), model(purchase(amount: 5000)));

      expect(await invoiceAmount("card_2026-12"), 5000);
      final card = await read("cards/uid/uid/card");
      expect(card?["value_spent"], 30000);
      expect(card?["percentage"], 3000);
      expect(( await read("releases/2026-11/uid/release") )?["invoice_id"], "card_2026-12");
    } );

    test( 'should move the purchase between the invoices of two cards', () async {
      await dataSource.createRelease(model(purchase()));

      await dataSource.updateRelease(model(purchase()), model(purchase(cardId: "other")));

      expect(await invoiceAmount("card_2026-12"), 0);
      expect(await invoiceAmount("other_2026-12"), 3500);
      expect(await cardSpent(), 25000);
      expect(await cardSpent("other"), 28500);
      expect(( await read("releases/2026-11/uid/release") )?["invoice_id"], "other_2026-12");
    } );

    test( 'should leave the invoice when the purchase changes to an account and enter it on the way back', () async {
      await dataSource.createRelease(model(purchase()));

      await dataSource.updateRelease(model(purchase()), model(buildRelease()));
      expect(await invoiceAmount("card_2026-12"), 0);
      expect(await balance("checking"), 146550);
      expect(( await read("releases/2026-11/uid/release") )?.containsKey("invoice_id"), isFalse);

      await dataSource.updateRelease(model(buildRelease()), model(purchase()));
      expect(await invoiceAmount("card_2026-12"), 3500);
      expect(await balance("checking"), 150050);
    } );

    test( 'should change only the description and the category in a closed invoice', () async {
      await seedInvoice(buildInvoice(month: 11));
      final closed = purchase(invoiceId: "card_2026-11");
      await seed("releases/2026-11/uid/release", model(closed).toJson());

      await dataSource.updateRelease(model(closed), model(purchase(description: "Cinema", categoryId: "leisure")));

      final saved = await read("releases/2026-11/uid/release");
      expect(saved?["description"], "Cinema");
      expect(saved?["invoice_id"], "card_2026-11");
      expect(await categorySpent("house"), 6500);
      expect(await categorySpent("leisure"), 13500);
      expect(await invoiceAmount("card_2026-11"), 3500);
      expect(await cardSpent(), 25000);

      await expectLater(dataSource.updateRelease(model(closed), model(purchase(amount: 1))), failsWith(ReleaseDataSourceImpl.invoiceClosedKey));
    } );

    test( 'should treat a purchase without a known invoice as closed', () async {
      await seed("releases/2026-11/uid/release", model(purchase()).toJson());
      await expectLater(dataSource.updateRelease(model(purchase()), model(purchase(amount: 1))), failsWith(ReleaseDataSourceImpl.invoiceClosedKey));

      await seed("releases/2026-11/uid/release", model(purchase(invoiceId: "missing")).toJson());
      await expectLater(dataSource.deleteRelease(model(purchase())), failsWith(ReleaseDataSourceImpl.invoiceClosedKey));
    } );

    test( 'should refuse an inactive account or card, writing nothing', () async {
      await dataSource.createRelease(model(buildRelease()));
      await db.doc("accounts/uid/uid/checking").update({"is_blocked": true});
      await expectLater(dataSource.updateRelease(model(buildRelease()), model(buildRelease(amount: 1))), failsWith(ReleaseDataSourceImpl.inactiveKey));
      expect(await balance("checking"), 146550);

      await dataSource.createRelease(model(purchase()));
      await db.doc("cards/uid/uid/card").update({"is_active": false});
      await expectLater(dataSource.deleteRelease(model(purchase())), failsWith(ReleaseDataSourceImpl.inactiveKey));
    } );

    test( 'should refuse another kind, a release that is gone and a category of another currency', () async {
      await dataSource.createRelease(model(buildRelease()));

      await expectLater(
        dataSource.updateRelease(model(buildRelease()), model(buildRelease(type: ReleaseTypeEnum.revenue))),
        failsWith(ReleaseDataSourceImpl.notEditableKey),
      );
      await expectLater(
        dataSource.updateRelease(model(buildRelease(id: "gone")), model(buildRelease(id: "gone"))),
        failsWith(ReleaseDataSourceImpl.changedKey),
      );
      await expectLater(
        dataSource.updateRelease(model(buildRelease()), model(buildRelease(categoryAmount: 10, categoryCoin: usd))),
        failsWith(ReleaseDataSourceImpl.categoryCoinMismatchKey),
      );
      expect(await balance("checking"), 146550);
    } );

    test( 'should convert the unexpected errors', () async {
      final failingDb = MocktailFirestore();
      final failing = ReleaseDataSourceImpl(failingDb, utils, clock);
      final signedOut = ReleaseDataSourceImpl(db, FirebaseUtilsImpl(MockFirebaseAuth()), clock);
      final release = model(buildRelease());

      await expectLater(signedOut.updateRelease(release, release), throwsA(isA<UnauthorizedException>()));
      when(() => failingDb.runTransaction<void>(any())).thenThrow(firestoreError());
      await expectLater(failing.updateRelease(release, release), throwsA(isA<ServerExceptions>()));
      when(() => failingDb.runTransaction<void>(any())).thenThrow(StateError("boom"));
      await expectLater(failing.deleteRelease(release), throwsA(isA<GeneralException>()));
    } );
  } );

  group( 'ReleaseDataSourceImpl.deleteRelease', () {
    test( 'should give everything back and remove the document', () async {
      await dataSource.createRelease(model(buildRelease()));
      await dataSource.deleteRelease(model(buildRelease()));

      expect(await balance("checking"), 150050);
      expect(await categorySpent("house"), 10000);
      expect(await read("releases/2026-11/uid/release"), isNull);
    } );

    test( 'should take a purchase out of the open invoice', () async {
      await dataSource.createRelease(model(purchase()));
      await dataSource.deleteRelease(model(purchase()));

      expect(await invoiceAmount("card_2026-12"), 0);
      expect(await cardSpent(), 25000);
      expect(await read("releases/2026-11/uid/release"), isNull);
    } );

    test( 'should refuse a purchase of a paid invoice, an investment and an invoice payment', () async {
      await seedInvoice(buildInvoice(status: InvoiceStatusEnum.paid));
      await seed("releases/2026-11/uid/release", model(purchase(invoiceId: "card_2026-12")).toJson());
      await expectLater(dataSource.deleteRelease(model(purchase())), failsWith(ReleaseDataSourceImpl.invoiceClosedKey));

      await seed("releases/2026-11/uid/investment", model(buildInvestment()).toJson());
      await expectLater(dataSource.deleteRelease(model(buildInvestment())), failsWith(ReleaseDataSourceImpl.notEditableKey));

      final payment = buildRelease(id: "card_2026-12", type: ReleaseTypeEnum.cardPayment, categoryId: "", paymentMethodId: "", invoiceId: "card_2026-12");
      await seed("releases/2026-11/uid/card_2026-12", model(payment).toJson());
      await expectLater(dataSource.deleteRelease(model(payment)), failsWith(ReleaseDataSourceImpl.notEditableKey));
    } );
  } );
}
