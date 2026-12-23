import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet with the currencies of the `coins` collection; the current main currency (by the
/// ISO code) is marked. Returns the chosen currency, or null when it is closed.
class MainCoinSheet extends StatelessWidget {
  final List<CoinEntity> coins;
  final String currentAcronym;
  const MainCoinSheet({ super.key, required this.coins, required this.currentAcronym });

  static Future<CoinEntity?> show( BuildContext context, { required List<CoinEntity> coins, required String currentAcronym } ) {
    return showModalBottomSheet<CoinEntity>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: ( _ ) => MainCoinSheet(coins: coins, currentAcronym: currentAcronym),
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Semantics(
              header: true,
              child: Text(
                FlutterI18n.translate(context, "pages.settings.preferences.main_coin"),
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),

          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [

                for ( final coin in coins )
                  ListTile(
                    minTileHeight: 56,
                    selected: coin.acronym == currentAcronym,
                    title: Text(FlutterI18n.translate(context, coin.name)),
                    subtitle: Text("${coin.acronym} · ${coin.symbol}"),
                    trailing: ( coin.acronym == currentAcronym )
                      ? Icon(Icons.check_rounded, color: theme.colorScheme.primary)
                      : null,
                    onTap: () => Navigator.of(context).pop(coin),
                  ),

              ],
            ),
          ),

        ],
      ),
    );
  }
}
