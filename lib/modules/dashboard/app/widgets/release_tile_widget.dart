import 'package:flutter/material.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/design_system/style/release_type_style.dart';
import 'package:ithring_vest/session.dart';

/// One of the last releases of the dashboard: description, date and signed amount.
class ReleaseTileWidget extends StatelessWidget {
  final ReleaseEntity release;
  final bool isHidden;
  const ReleaseTileWidget({ super.key, required this.release, this.isHidden = false });

  static const String hiddenValue = "••••••";

  String _amount() {
    final coin = release.coin;
    final value = Session.coinFormatter.intToCoin(
      release.amount,
      leftSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
      decimalPlaces: coin.decimalPlaces,
    );

    if ( release.type.isExpense ) {
      return "- $value";
    }

    if ( release.type.isRevenue ) {
      return "+ $value";
    }

    return value;
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final color = ReleaseTypeStyle.colorOf(context, release.type);
    final date = MaterialLocalizations.of(context).formatMediumDate(release.date.toLocal());
    final amount = ( isHidden ) ? hiddenValue : _amount();
    final type = FlutterI18n.translate(context, "pages.releases.types.${release.type.name}");

    return Semantics(
      container: true,
      label: "$type, ${release.description}, $date, $amount",
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          spacing: 12,
          children: [

            CircleAvatar(
              radius: 20,
              backgroundColor: color.withValues(alpha: 0.2),
              child: Icon(ReleaseTypeStyle.iconOf(release.type), color: color, size: 20),
            ),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text(
                    release.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                  ),

                  Text(
                    date,
                    style: theme.textTheme.bodySmall,
                  ),

                ],
              ),
            ),

            Text(
              amount,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),

          ],
        ),
      ),
    );
  }
}
