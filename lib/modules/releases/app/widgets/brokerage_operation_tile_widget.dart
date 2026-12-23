import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/usecases/brokerage_note_calculator.dart';
import 'package:ithring_vest/design_system/formatters/quote_formatter.dart';
import 'package:ithring_vest/design_system/style/theme/app_semantic_colors.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_option.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_options_sheet.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// One operation of the note in the review: purchase or sale, the security, the editable ticker,
/// the existing asset or the type of the new one, and the value with the allocated fee.
class BrokerageOperationTileWidget extends StatelessWidget {
  final BrokerageImportItem item;
  final int fee;
  final CoinEntity coin;
  final List<TypeAccountEntity> types;

  /// i18n key of the problem of the operation, or null.
  final String? error;
  final ValueChanged<String> onTickerChanged;
  final ValueChanged<TypeAccountEntity> onTypeSelected;
  const BrokerageOperationTileWidget({
    super.key,
    required this.item,
    required this.fee,
    required this.coin,
    required this.types,
    required this.error,
    required this.onTickerChanged,
    required this.onTypeSelected,
  });

  String _money( int value ) {
    return Session.coinFormatter.intToCoin(
      value,
      leftSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
      decimalPlaces: coin.decimalPlaces,
    );
  }

  Future<void> _chooseType( BuildContext context ) async {
    final type = await ReleaseOptionsSheet.show<TypeAccountEntity>(
      context,
      title: "pages.brokerage_import.review.asset_type",
      options: [
        for ( final type in types )
          ReleaseOption(
            value: type,
            title: FlutterI18n.translate(context, type.name),
            subtitle: "",
            leading: AppIconWidget(icon: type.icon),
          ),
      ],
      selected: item.type,
    );

    if ( type != null ) {
      onTypeSelected(type);
    }
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final operation = item.operation;
    final isSupported = operation.market.isSupported;
    final isBuy = operation.operation.isBuy;
    final color = isBuy ? semantic.expense : semantic.revenue;
    final asset = item.asset;
    final type = item.type;
    final total = BrokerageNoteCalculator.operationAmount(operation, fee);
    final error = this.error;

    final badge = !isSupported
        ? "pages.brokerage_import.review.unsupported"
        : ( asset != null ? "pages.brokerage_import.review.existing_asset" : "pages.brokerage_import.review.new_asset" );

    return Opacity(
      opacity: isSupported ? 1 : 0.6,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [

              Row(
                spacing: 8,
                children: [

                  Text(
                    FlutterI18n.translate(context, "pages.brokerage_import.review.${isBuy ? "buy" : "sell"}"),
                    style: theme.textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.bold),
                  ),

                  if ( operation.isDayTrade )
                    Text(
                      FlutterI18n.translate(context, "pages.brokerage_import.review.day_trade"),
                      style: theme.textTheme.labelSmall,
                    ),

                  const Spacer(),

                  Text(
                    FlutterI18n.translate(context, badge),
                    style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),

                ],
              ),

              Text(operation.security, style: theme.textTheme.bodyMedium),

              if ( isSupported ) ...[

                TextFormField(
                  initialValue: item.ticker,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: onTickerChanged,
                  decoration: InputDecoration(
                    labelText: FlutterI18n.translate(context, "pages.brokerage_import.review.ticker"),
                    errorText: ( error == "validations.invalid.brokerage_ticker" ) ? FlutterI18n.translate(context, error ?? "") : null,
                  ),
                ),

                if ( asset == null )
                  Semantics(
                    button: true,
                    label: "${FlutterI18n.translate(context, "pages.brokerage_import.review.asset_type")}: ${( type == null ) ? "" : FlutterI18n.translate(context, type.name)}",
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: () => _chooseType(context),
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: FlutterI18n.translate(context, "pages.brokerage_import.review.asset_type"),
                          errorText: ( error == "validations.required.brokerage_asset_type" ) ? FlutterI18n.translate(context, error ?? "") : null,
                          suffixIcon: const Icon(Icons.arrow_drop_down),
                        ),
                        child: Text(( type == null ) ? FlutterI18n.translate(context, "pages.brokerage_import.review.choose_type") : FlutterI18n.translate(context, type.name)),
                      ),
                    ),
                  ),

              ],

              Semantics(
                label: FlutterI18n.translate(context, "pages.brokerage_import.review.values_semantics", translationParams: {
                  "qtd": QuoteFormatter.quantity(operation.quantity),
                  "price": _money(operation.price),
                  "fee": _money(fee),
                  "total": _money(total),
                }),
                excludeSemantics: true,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        "${QuoteFormatter.quantity(operation.quantity)} × ${_money(operation.price)}"
                        " · ${FlutterI18n.translate(context, "pages.brokerage_import.review.fee")}: ${_money(fee)}",
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    Text(_money(total), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }
}
