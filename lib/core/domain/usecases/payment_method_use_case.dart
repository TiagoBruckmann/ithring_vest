import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/payment_method_repo.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

@injectable
class PaymentMethodUseCase {
  final PaymentMethodRepo _repo;
  PaymentMethodUseCase( this._repo );

  Future<Either<Failure, List<PaymentMethodEntity>>> getPaymentMethods() async {
    return _repo.getPaymentMethods();
  }
}
