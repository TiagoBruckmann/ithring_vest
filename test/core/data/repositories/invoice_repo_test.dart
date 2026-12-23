import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/model/invoice_model.dart';
import 'package:ithring_vest/core/data/repositories/invoice_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures/invoice_fixtures.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockInvoiceDataSource dataSource;

  setUp( () => dataSource = MockInvoiceDataSource() );

  group( 'InvoiceRepoImpl.getInvoice', () {
    test( 'should return the invoice', () async {
      when(() => dataSource.getInvoice("card_2026-12")).thenAnswer((_) async => InvoiceModel.fromEntity(buildInvoice()));

      final result = await InvoiceRepoImpl(dataSource).getInvoice("card_2026-12");

      expect(result.getRight().toNullable()?.id, "card_2026-12");
    } );

    test( 'should convert the exception into a failure', () async {
      when(() => dataSource.getInvoice(any())).thenThrow(ServerExceptions("unavailable"));

      final result = await InvoiceRepoImpl(dataSource).getInvoice("card_2026-12");

      expect(result.getLeft().toNullable(), ServerFailure("toast.error.server"));
    } );
  } );
}
