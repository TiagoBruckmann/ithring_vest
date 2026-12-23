import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/invoice_status_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/invoice_use_case.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixed_clock.dart';
import '../../../helpers/fixtures/invoice_fixtures.dart';
import '../../../helpers/fixtures/release_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockInvoiceRepo repo;
  late InvoiceUseCase useCase;

  setUp( () {
    repo = MockInvoiceRepo();
    useCase = InvoiceUseCase(repo, FixedClock(releaseNow));
  } );

  ReleaseEntity purchase({ String invoiceId = "card_2026-12" }) => buildRelease(accountId: "", cardId: "card", invoiceId: invoiceId);

  Future<bool?> isLocked( ReleaseEntity release ) async => ( await useCase.isLocked(release) ).getRight().toNullable();

  group( 'InvoiceUseCase.isLocked', () {
    test( 'should never lock a release not paid with credit, without reading anything', () async {
      expect(await isLocked(buildRelease()), isFalse);
      verifyNever(() => repo.getInvoice(any()));
    } );

    test( 'should keep free a purchase of an open invoice', () async {
      when(() => repo.getInvoice("card_2026-12")).thenAnswer((_) async => right(buildInvoice()));
      expect(await isLocked(purchase()), isFalse);
    } );

    test( 'should lock a purchase of a closed or paid invoice', () async {
      when(() => repo.getInvoice("card_2026-11")).thenAnswer((_) async => right(buildInvoice(month: 11)));
      when(() => repo.getInvoice("card_2026-12")).thenAnswer((_) async => right(buildInvoice(status: InvoiceStatusEnum.paid)));

      expect(await isLocked(purchase(invoiceId: "card_2026-11")), isTrue);
      expect(await isLocked(purchase()), isTrue);
    } );

    test( 'should lock a purchase without a known invoice', () async {
      when(() => repo.getInvoice(any())).thenAnswer((_) async => right(null));

      expect(await isLocked(purchase(invoiceId: "")), isTrue);
      expect(await isLocked(purchase()), isTrue);
    } );

    test( 'should return the failure of the repo', () async {
      when(() => repo.getInvoice(any())).thenAnswer((_) async => left(ServerFailure("toast.error.server")));
      expect(( await useCase.isLocked(purchase()) ).getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );
}
