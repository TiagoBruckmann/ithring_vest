import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/design_system/style/release_type_style.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// A release of a list: description, date (or type) and signed amount.
/// A transfer to another currency shows the amount received at the destination, with the amount
/// sent (in the currency of the origin) below it; an investment in an asset of another currency
/// shows the value in the currency of the asset below the amount of the account.
class ReleaseTileWidget extends StatelessWidget {
  final ReleaseEntity release;
  final bool isHidden;

  /// Lists already grouped by day show the type of the release instead of the date.
  final bool showDate;

  /// Opens the release; null for a tile that only shows it.
  final VoidCallback? onTap;
  const ReleaseTileWidget({ super.key, required this.release, this.isHidden = false, this.showDate = true, this.onTap });

  static const String hiddenValue = "••••••";

  static String _format( int value, CoinEntity coin ) {
    return Session.coinFormatter.intToCoin(
      value,
      leftSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
      decimalPlaces: coin.decimalPlaces,
    );
  }

  String _amount() {
    final destinationCoin = release.destinationCoin;
    if ( release.isCrossCurrencyTransfer && destinationCoin != null ) {
      return _format(release.destinationAmount, destinationCoin);
    }

    final value = _format(release.amount, release.coin);

    if ( release.type.isExpense ) {
      return "- $value";
    }

    if ( release.type.isRevenue ) {
      return "+ $value";
    }

    return value;
  }

  /// Second amount, only between currencies: the amount sent in the currency of the origin of a
  /// transfer, or the value in the currency of the asset of an investment.
  String? _secondaryAmount() {
    if ( isHidden ) {
      return null;
    }

    if ( release.isCrossCurrencyTransfer ) {
      return _format(release.amount, release.coin);
    }

    final assetCoin = release.assetCoin;
    if ( release.isCrossCurrencyAsset && assetCoin != null ) {
      return _format(release.assetAmount, assetCoin);
    }

    return null;
  }

  /// Kind of the release; an investment also shows its operation (e.g. "Investment · Buy").
  String _type( BuildContext context ) {
    final type = FlutterI18n.translate(context, "pages.releases.types.${release.type.key}");
    if ( !release.type.isInvestment ) {
      return type;
    }

    return "$type · ${FlutterI18n.translate(context, "pages.releases.operations.${release.operation.name}")}";
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final color = ReleaseTypeStyle.colorOf(context, release.type);
    final date = MaterialLocalizations.of(context).formatMediumDate(release.date.toLocal());
    final amount = ( isHidden ) ? hiddenValue : _amount();
    final originAmount = _secondaryAmount();
    final type = _type(context);

    return Semantics(
      container: true,
      label: "$type, ${release.description}, $date, $amount${( originAmount == null ) ? "" : ", $originAmount"}",
      excludeSemantics: true,
      button: onTap != null,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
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
                      ( showDate ) ? date : type,
                      style: theme.textTheme.bodySmall,
                    ),

                  ],
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [

                  Text(
                    amount,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  if ( originAmount != null )
                    Text(
                      originAmount,
                      style: theme.textTheme.bodySmall,
                    ),

                ],
              ),

            ],
          ),
        ),
      ),
    );
  }
}
