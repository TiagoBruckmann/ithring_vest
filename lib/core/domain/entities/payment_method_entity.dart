import 'package:equatable/equatable.dart';

/// Payment method of an expense (default collection `payment_methods`, maintained by the liquibase).
/// [name] is an i18n key, e.g. "payment_method.credit".
class PaymentMethodEntity extends Equatable {
  final String id, name;
  const PaymentMethodEntity({ required this.id, required this.name });

  /// The credit method charges a credit card instead of an account.
  static const String creditName = "payment_method.credit";

  /// Order shown in the release page; unknown methods go to the end.
  static const List<String> displayOrder = [
    "payment_method.pix",
    creditName,
    "payment_method.debit",
    "payment_method.money",
    "payment_method.bank_slip",
    "payment_method.voucher",
    "payment_method.ted",
  ];

  bool get isCredit => name == creditName;

  int get displayPriority {
    final index = displayOrder.indexOf(name);
    return ( index < 0 ) ? displayOrder.length : index;
  }

  @override
  List<Object?> get props => [id, name];
}
