import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';

class PaymentMethodModel extends PaymentMethodEntity {
  const PaymentMethodModel({ required super.id, required super.name });

  factory PaymentMethodModel.fromJson( Map<String, dynamic> json ) {
    return PaymentMethodModel(
      id: json["id"] as String,
      name: json["name"] as String,
    );
  }
}
