import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/invoice_entity.dart';
import 'package:ithring_vest/core/domain/enums/invoice_status_enum.dart';

/// Document `invoices/{uid}/{uid}/{cardId}_{yyyy-MM}`, shared with the routine that pays the
/// invoices on the due date.
class InvoiceModel extends InvoiceEntity {
  const InvoiceModel({
    required super.cardId,
    required super.monthKey,
    required super.closingDate,
    required super.dueDate,
    required super.amount,
    required super.coin,
    super.status,
  });

  factory InvoiceModel.fromJson( Map<String, dynamic> json ) {
    final acronym = json["coin_acronym"] as String;
    return InvoiceModel(
      cardId: json["card_id"] as String,
      monthKey: json["month_key"] as String,
      closingDate: DateTime.parse(json["closing_date"] as String),
      dueDate: DateTime.parse(json["due_date"] as String),
      amount: json["amount"] as int,
      coin: CoinEntity(
        name: "coins.$acronym",
        acronym: acronym,
        symbol: json["coin_symbol"] as String,
        thousandSeparator: json["thousand_separator"] as String,
        decimalSeparator: json["decimal_separator"] as String,
        decimalPlaces: json["decimal_places"] as int,
      ),
      status: InvoiceStatusEnum.fromName(json["status"] as String),
    );
  }

  factory InvoiceModel.fromEntity( InvoiceEntity entity ) {
    return InvoiceModel(
      cardId: entity.cardId,
      monthKey: entity.monthKey,
      closingDate: entity.closingDate,
      dueDate: entity.dueDate,
      amount: entity.amount,
      coin: entity.coin,
      status: entity.status,
    );
  }

  /// Full document, written when the first purchase of the invoice is registered.
  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "card_id": cardId,
      "month_key": monthKey,
      "closing_date": closingDate.toUtc().toIso8601String(),
      "due_date": dueDate.toUtc().toIso8601String(),
      "amount": amount,
      "coin_acronym": coin.acronym,
      "coin_symbol": coin.symbol,
      "thousand_separator": coin.thousandSeparator,
      "decimal_separator": coin.decimalSeparator,
      "decimal_places": coin.decimalPlaces,
      "status": status.name,
      "paid_at": null,
      "created_at": DateTime.now().toUtc().toIso8601String(),
    };
  }
}
