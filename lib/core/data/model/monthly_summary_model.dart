import 'package:ithring_vest/core/data/model/exchange_rate_model.dart';
import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';

class MonthlySummaryModel extends MonthlySummaryEntity {
  const MonthlySummaryModel({
    required super.monthKey,
    required super.revenue,
    required super.essentialSpent,
    required super.nonEssentialSpent,
    required super.coinAcronym,
    super.investments,
    super.exchangeRates,
    super.isPartial,
  });

  factory MonthlySummaryModel.fromJson( Map<String, dynamic> json ) {
    return MonthlySummaryModel(
      monthKey: json["month_key"] as String,
      revenue: json["revenue"] as int,
      essentialSpent: json["essential_spent"] as int,
      nonEssentialSpent: json["non_essential_spent"] as int,
      // Required: a summary cached before the investments fails to load and the month is read again.
      investments: json["investments"] as int,
      coinAcronym: json["coin_acronym"] as String,
      // Only months with categories in other currencies have rates.
      exchangeRates: ( json["exchange_rates"] as List<dynamic>? ?? const [] )
          .map((rate) => ExchangeRateModel.fromJson(rate as Map<String, dynamic>))
          .toList(),
      isPartial: json["is_partial"] as bool? ?? false,
    );
  }

  factory MonthlySummaryModel.fromEntity( MonthlySummaryEntity summary ) {
    return MonthlySummaryModel(
      monthKey: summary.monthKey,
      revenue: summary.revenue,
      essentialSpent: summary.essentialSpent,
      nonEssentialSpent: summary.nonEssentialSpent,
      investments: summary.investments,
      coinAcronym: summary.coinAcronym,
      exchangeRates: summary.exchangeRates,
      isPartial: summary.isPartial,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "month_key": monthKey,
      "revenue": revenue,
      "essential_spent": essentialSpent,
      "non_essential_spent": nonEssentialSpent,
      "investments": investments,
      "coin_acronym": coinAcronym,
      "exchange_rates": exchangeRates.map((rate) => ExchangeRateModel.fromEntity(rate).toJson()).toList(),
      "is_partial": isPartial,
    };
  }
}
