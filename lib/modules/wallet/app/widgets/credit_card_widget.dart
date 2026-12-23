import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/routes/paths/wallet_path.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class CreditCardWidget extends StatelessWidget {
  final CardEntity card;
  const CreditCardWidget({ super.key, required this.card });

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => Session.navigation.push(WalletPath().addCard, object: card),
      child: Container(
        padding: EdgeInsets.symmetric( horizontal: 10, vertical: 8 ),
        width: MediaQuery.of(context).size.width / 1.5,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            begin: AlignmentGeometry.topLeft,
            end: AlignmentGeometry.bottomCenter,
            colors: [
              theme.colorScheme.secondary,
              theme.snackBarTheme.backgroundColor!,
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [

                Text(
                  card.name,
                  style: theme.textTheme.titleMedium,
                ),

                Icon(
                  ( card.isActive )
                      ? Icons.check_circle
                      : Icons.lock_open_outlined,
                  color: ( card.isActive )
                      ? theme.primaryColor
                      : theme.colorScheme.error,
                  size: 18,
                )

              ],
            ),

            Padding(
              padding: const EdgeInsets.only( top: 5 ),
              child: Text(
                FlutterI18n.translate(context, "pages.wallet.credit_card.expended"),
                style: theme.textTheme.bodyMedium,
              ),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [

                Text(
                  card.valueSpent,
                  style: theme.textTheme.titleSmall!.apply(
                    color: theme.colorScheme.onPrimary,
                  ),
                ),

                Text(
                  Session.coinFormatter.intToPercentage(card.usedPercentage),
                  style: theme.textTheme.titleSmall!.apply(
                    color: theme.primaryColor,
                  ),
                ),

              ],
            ),

            LinearProgressIndicator(
              // usedPercentage is the percentage multiplied by 100 (5000 = 50%).
              value: ( card.usedPercentage / 10000 ).clamp(0, 1).toDouble(),
              backgroundColor: theme.bottomNavigationBarTheme.unselectedItemColor!,
              color: ( card.usedPercentage > 8000 )
                ? theme.colorScheme.error
                : ( card.usedPercentage > 5000 )
                ? theme.colorScheme.onTertiary
                : theme.primaryColor,
            ),

            Padding(
              padding: const EdgeInsets.only( top: 5 ),
              child: Text(
                FlutterI18n.translate(context, "pages.wallet.credit_card.available"),
                style: theme.textTheme.bodyMedium!.apply(
                  color: theme.colorScheme.onPrimary,
                ),
              ),
            ),

            Text(
              card.getAvailableAmount(),
              style: theme.textTheme.titleSmall!.apply(
                color: theme.colorScheme.onPrimary,
              ),
            ),

            Text(
              FlutterI18n.translate(context, "pages.wallet.credit_card.limit", translationParams: {"limit": card.valueLimit}),
              style: theme.textTheme.bodyMedium,
            ),

            Divider(
              height: 25,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [

                Expanded(
                  flex: 3,
                  child: Text(
                    FlutterI18n.translate(context, "pages.wallet.credit_card.closed_date"),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),

                Expanded(
                  flex: 2,
                  child: Text(
                    FlutterI18n.translate(context, "pages.wallet.credit_card.due_date"),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),

              ],
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [

                Expanded(
                  flex: 3,
                  child: Text(
                    FlutterI18n.translate(context, "pages.wallet.credit_card.close_day", translationParams: {"day": card.closedDate.toString()}),
                    style: theme.textTheme.titleSmall!.apply(
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),

                Expanded(
                  flex: 2,
                  child: Text(
                    FlutterI18n.translate(context, "pages.wallet.credit_card.close_day", translationParams: {"day": card.dueDate.toString()}),
                    style: theme.textTheme.titleSmall!.apply(
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),

              ],
            ),

          ],
        ),
      ),
    );
  }
}
