import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/usecases/investment_calculator.dart';
import 'package:ithring_vest/design_system/formatters/quote_formatter.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Position of the asset after the investment (invested value, quantity and average price),
/// updated while the value and the quantity are typed. A sale above the position shows a warning.
class InvestmentPreviewWidget extends StatelessWidget {
  final AccountEntity asset;
  final InvestmentOperationEnum operation;

  /// Value of the investment in the currency of the asset (the amount itself, or the converted one).
  final TextEditingController valueController;
  final TextEditingController quantityController;
  final CoinEntity assetCoin;
  final Color color;
  const InvestmentPreviewWidget({
    super.key,
    required this.asset,
    required this.operation,
    required this.valueController,
    required this.quantityController,
    required this.assetCoin,
    required this.color,
  });

  String _money( int value ) {
    return Session.coinFormatter.intToCoin(
      value,
      leftSymbol: assetCoin.symbol,
      thousandSeparator: assetCoin.thousandSeparator,
      decimalSeparator: assetCoin.decimalSeparator,
      decimalPlaces: assetCoin.decimalPlaces,
    );
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([valueController, quantityController]),
      builder: ( context, _ ) {

        final value = Session.coinFormatter.maskToInt(
          valueController.text,
          thousandSeparator: assetCoin.thousandSeparator,
          decimalSeparator: assetCoin.decimalSeparator,
        );

        final quantity = InvestmentCalculator.parseQuantity(quantityController.text);
        final position = InvestmentCalculator.apply(
          operation: operation,
          position: InvestmentPosition(amount: asset.amountInCents, quantity: asset.qtdStock),
          value: value,
          quantity: quantity ?? 0,
          hasQuantity: asset.hasQtdStock,
        );

        final averagePrice = ( position == null ) ? null : InvestmentCalculator.averagePrice(position);
        final lines = <String>[
          if ( position != null )
            "${FlutterI18n.translate(context, "pages.releases.asset_after.invested")}: ${_money(position.amount)}",
          if ( position != null && asset.hasQtdStock )
            "${FlutterI18n.translate(context, "pages.releases.asset_after.quantity")}: ${QuoteFormatter.quantity(position.quantity)}",
          if ( averagePrice != null )
            "${FlutterI18n.translate(context, "pages.releases.asset_after.average_price")}: ${_money(averagePrice)}",
        ];

        final title = FlutterI18n.translate(context, "pages.releases.asset_after.title", translationParams: {"asset": asset.name});
        // Without a valid quantity the position is unknown; only a typed sale can be above it.
        final isSellAbove = operation.isSell && ( !asset.hasQtdStock || quantity != null );
        final warning = ( position == null ) ? FlutterI18n.translate(context, "pages.releases.asset_after.${isSellAbove ? "sell_warning" : "invalid"}") : null;

        return Semantics(
          container: true,
          label: "$title: ${warning ?? lines.join(", ")}",
          excludeSemantics: true,
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only( bottom: 16 ),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppSemanticColors.of(context).subtleBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [

                Text(
                  title,
                  style: theme.textTheme.bodyMedium,
                ),

                if ( warning != null )
                  Text(
                    warning,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppSemanticColors.of(context).expense,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                for ( final line in lines )
                  Text(
                    line,
                    style: theme.textTheme.titleSmall?.copyWith(color: color),
                  ),

              ],
            ),
          ),
        );

      },
    );
  }
}
