import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/payment_method_use_case.dart';
import 'package:mobx/mobx.dart';

part 'payment_method_mobx.g.dart';

/// Payment methods of the expenses (default collection, read only): loaded once per session.
@lazySingleton
class PaymentMethodMobx extends _PaymentMethodMobx with _$PaymentMethodMobx {
  PaymentMethodMobx( super.paymentMethodUseCase );
}

abstract class _PaymentMethodMobx with Store {

  final PaymentMethodUseCase _paymentMethodUseCase;

  _PaymentMethodMobx( this._paymentMethodUseCase );

  ObservableList<PaymentMethodEntity> paymentMethods = ObservableList();

  @observable
  bool isLoaded = false;

  @observable
  StoreResult? loadResult;

  /// Load in progress, awaited by the callers that arrive before it ends.
  Future<void>? _request;

  /// The collection is maintained by the liquibase and rarely changes: it is read once per session.
  @action
  Future<void> getPaymentMethods({ bool forceRefresh = false }) async {
    final pending = _request;
    if ( pending != null && !forceRefresh ) {
      return pending;
    }

    if ( isLoaded && !forceRefresh ) {
      return;
    }

    final request = _fetch();
    _request = request;
    try {
      await request;
    } finally {
      if ( identical(_request, request) ) {
        _request = null;
      }
    }
  }

  @action
  Future<void> _fetch() async {
    final response = await _paymentMethodUseCase.getPaymentMethods();
    _applyPaymentMethods(response.fold(
      ( failure ) {
        loadResult = StoreFailure(failure.message);
        return null;
      },
      ( methods ) => methods,
    ));
  }

  @action
  void _applyPaymentMethods( List<PaymentMethodEntity>? methods ) {
    if ( methods == null ) {
      return;
    }

    paymentMethods
      ..clear()
      ..addAll(methods);
    loadResult = null;
    isLoaded = true;
  }

  /// Clears everything kept in memory (used on logout).
  @action
  void reset() {
    paymentMethods.clear();
    isLoaded = false;
    loadResult = null;
    _request = null;
  }

}
