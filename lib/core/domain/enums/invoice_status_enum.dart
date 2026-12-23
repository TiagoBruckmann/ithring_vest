/// Status of a credit card invoice. "Closed" is not a status: it comes from the closing date.
enum InvoiceStatusEnum {
  open,

  /// Debited from the linked account on the due date (done outside the app).
  paid;

  bool get isPaid => this == InvoiceStatusEnum.paid;

  /// Status persisted in the invoice document; an unknown value is a corrupted document.
  static InvoiceStatusEnum fromName( String name ) {
    return InvoiceStatusEnum.values.firstWhere(
      (status) => status.name == name,
      orElse: () => throw FormatException("Unknown invoice status: $name"),
    );
  }
}
