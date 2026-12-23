import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/invoice_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/domain/entities/invoice_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class InvoiceRepo {
  Future<Either<Failure, InvoiceEntity?>> getInvoice( String id );
}

@Injectable(as: InvoiceRepo)
class InvoiceRepoImpl implements InvoiceRepo {
  final InvoiceDataSource _dataSource;
  InvoiceRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, InvoiceEntity?>> getInvoice( String id ) async {
    try {
      final result = await _dataSource.getInvoice(id);
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }
}
