import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/payment_method_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class PaymentMethodRepo {
  Future<Either<Failure, List<PaymentMethodEntity>>> getPaymentMethods();
}

@Injectable(as: PaymentMethodRepo)
class PaymentMethodRepoImpl implements PaymentMethodRepo {
  final PaymentMethodDataSource _dataSource;
  PaymentMethodRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, List<PaymentMethodEntity>>> getPaymentMethods() async {
    try {
      final result = await _dataSource.getPaymentMethods();
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }
}
