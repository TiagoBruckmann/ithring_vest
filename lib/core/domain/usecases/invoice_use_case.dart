import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/invoice_repo.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';

@injectable
class InvoiceUseCase {
  final InvoiceRepo _repo;
  final AppClock _clock;
  InvoiceUseCase( this._repo, this._clock );

  /// The purchase is in an invoice already closed or paid: only its description and category can
  /// change. A purchase without a known invoice is treated the same way (its total cannot be
  /// corrected). Releases not paid with credit are never locked.
  Future<Either<Failure, bool>> isLocked( ReleaseEntity release ) async {
    if ( !release.isCredit ) {
      return right(false);
    }

    if ( release.invoiceId.isEmpty ) {
      return right(true);
    }

    final response = await _repo.getInvoice(release.invoiceId);
    return response.map((invoice) => invoice == null || invoice.isLocked(_clock.now()));
  }
}
