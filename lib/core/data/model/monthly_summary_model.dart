import 'package:ithring_vest/core/domain/entities/monthly_summary_entity.dart';

class MonthlySummaryModel extends MonthlySummaryEntity {
  const MonthlySummaryModel({
    required super.monthKey,
    required super.revenue,
    required super.essentialSpent,
    required super.nonEssentialSpent,
    required super.coinAcronym,
  });

  factory MonthlySummaryModel.fromJson( Map<String, dynamic> json ) {
    return MonthlySummaryModel(
      monthKey: json["month_key"] as String,
      revenue: json["revenue"] as int,
      essentialSpent: json["essential_spent"] as int,
      nonEssentialSpent: json["non_essential_spent"] as int,
      coinAcronym: json["coin_acronym"] as String,
    );
  }

  factory MonthlySummaryModel.fromEntity( MonthlySummaryEntity summary ) {
    return MonthlySummaryModel(
      monthKey: summary.monthKey,
      revenue: summary.revenue,
      essentialSpent: summary.essentialSpent,
      nonEssentialSpent: summary.nonEssentialSpent,
      coinAcronym: summary.coinAcronym,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "month_key": monthKey,
      "revenue": revenue,
      "essential_spent": essentialSpent,
      "non_essential_spent": nonEssentialSpent,
      "coin_acronym": coinAcronym,
    };
  }
}
