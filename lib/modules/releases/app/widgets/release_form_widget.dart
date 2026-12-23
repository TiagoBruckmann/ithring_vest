import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:intl/intl.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart';
import 'package:ithring_vest/core/routes/paths/releases_path.dart';
import 'package:ithring_vest/design_system/formatters/quote_formatter.dart';
import 'package:ithring_vest/design_system/style/release_type_style.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_cubit.dart';
import 'package:ithring_vest/modules/releases/app/widgets/coming_soon_action_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/investment_operation_chips_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/investment_preview_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/payment_method_chips_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_amount_field_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_balance_preview_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_category_picker_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_date_chips_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_notice_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_option.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_options_sheet.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_selector_tile_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_type_tabs_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

/// Form of a new release, or of one being edited (the kind is fixed). The sections change with the
/// kind (expense, revenue, transfer or investment).
class ReleaseFormWidget extends StatefulWidget {
  final ReleaseFormCubit cubit;
  final ReleaseFormReadyState state;
  final DateTime today;
  const ReleaseFormWidget({ super.key, required this.cubit, required this.state, required this.today });

  @override
  State<ReleaseFormWidget> createState() => _ReleaseFormWidgetState();
}

class _ReleaseFormWidgetState extends State<ReleaseFormWidget> {

  final _formKey = GlobalKey<FormState>();

  ReleaseFormCubit get cubit => widget.cubit;

  ReleaseFormReadyState get state => widget.state;

  void _submit() {
    if ( !( _formKey.currentState?.validate() ?? false ) ) {
      return showError("toast.error.invalid_fields_red_validations");
    }

    cubit.save();
  }

  String? _translate( String? key ) => ( key == null ) ? null : FlutterI18n.translate(context, key);

  ReleaseOption<AccountEntity> _accountOption( AccountEntity account ) {
    return ReleaseOption(
      value: account,
      title: account.name,
      subtitle: "${FlutterI18n.translate(context, "pages.releases.current_balance")}: ${account.amount}",
      leading: AppIconWidget(icon: account.icon),
    );
  }

  ReleaseOption<CardEntity> _cardOption( CardEntity card ) {
    return ReleaseOption(
      value: card,
      title: card.name,
      subtitle: "${FlutterI18n.translate(context, "pages.releases.available_limit")}: ${card.getAvailableAmount()}",
      leading: const Icon(Icons.credit_card),
    );
  }

  Future<void> _chooseAccount({ required String title, required List<AccountEntity> options, required AccountEntity? selected, required ValueChanged<AccountEntity> onSelected }) async {
    final account = await ReleaseOptionsSheet.show<AccountEntity>(
      context,
      title: title,
      options: options.map(_accountOption).toList(),
      selected: selected,
    );

    if ( account != null ) {
      onSelected(account);
    }
  }

  ReleaseOption<AccountEntity> _assetOption( AccountEntity asset ) {
    return ReleaseOption(
      value: asset,
      title: asset.name,
      subtitle: _assetPosition(context, asset),
      leading: AppIconWidget(icon: asset.icon),
    );
  }

  Future<void> _chooseAsset() async {
    final asset = await ReleaseOptionsSheet.show<AccountEntity>(
      context,
      title: "pages.releases.asset",
      options: state.assetOptions.map(_assetOption).toList(),
      selected: state.asset,
    );

    if ( asset != null ) {
      cubit.selectAsset(asset);
    }
  }

  Future<void> _chooseCard() async {
    final card = await ReleaseOptionsSheet.show<CardEntity>(
      context,
      title: "pages.releases.card",
      options: state.cards.map(_cardOption).toList(),
      selected: state.card,
    );

    if ( card != null ) {
      cubit.selectCard(card);
    }
  }

  @override
  Widget build(BuildContext context) {

    final type = state.type;
    final color = ReleaseTypeStyle.colorOf(context, type);
    final coin = state.coin;
    final asset = state.asset;
    final isEditing = state.editing != null;
    final isLocked = state.isInvoiceClosed;

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            if ( !isEditing )
              ReleaseTypeTabsWidget(
                selected: type,
                onSelected: cubit.selectType,
              ),

            if ( isLocked )
              const ReleaseNoticeWidget(text: "pages.releases.detail.invoice_closed"),

            const _SectionTitle( text: "pages.releases.amount" ),

            ReleaseAmountFieldWidget(
              // The mask belongs to the currency: a new controller rebuilds the field.
              key: ObjectKey(state.amountController),
              controller: state.amountController,
              color: color,
              isEnabled: !isLocked,
              semanticsLabel: FlutterI18n.translate(context, "pages.releases.amount"),
              validator: ( value ) => _translate(cubit.validateAmount(value ?? "", coin)),
              onChanged: ( _ ) => cubit.onAmountChanged(),
            ),

            if ( type.hasCategory && !isEditing )
              ComingSoonActionWidget(
                icon: ( type.isExpense ) ? Icons.calendar_view_month_outlined : Icons.repeat,
                text: "pages.releases.${( type.isExpense ) ? "add_installments" : "add_recurrence"}",
              ),

            const _SectionTitle( text: "pages.releases.description" ),

            TextFormField(
              controller: cubit.descriptionController,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              maxLength: ReleaseUseCase.descriptionMaxLength,
              validator: ( value ) => _translate(cubit.validateDescription(value ?? "")),
              decoration: InputDecoration(
                hintText: FlutterI18n.translate(context, "pages.releases.description_hint.${type.name}"),
              ),
            ),

            if ( type.isInvestment )
              _InvestmentSection(
                state: state,
                cubit: cubit,
                color: color,
                onChooseAsset: _chooseAsset,
                onChooseAccount: () => _chooseAccount(
                  title: "pages.releases.investment_account.${state.operation.name}",
                  options: state.accountOptions,
                  selected: state.account,
                  onSelected: cubit.selectAccount,
                ),
                validateQuantity: ( value ) => _translate(cubit.validateQuantity(value ?? "")),
                validateAssetAmount: ( value ) => _translate(cubit.validateAssetAmount(value ?? "", state.assetCoin)),
              )
            else if ( type.isTransfer )
              _TransferSection(
                state: state,
                cubit: cubit,
                onChooseOrigin: () => _chooseAccount(
                  title: "pages.releases.origin",
                  options: state.accounts,
                  selected: state.account,
                  onSelected: cubit.selectAccount,
                ),
                onChooseDestination: () => _chooseAccount(
                  title: "pages.releases.destination",
                  options: state.destinationOptions,
                  selected: state.destination,
                  onSelected: cubit.selectDestination,
                ),
                validateAmount: ( value ) => _translate(cubit.validateAmount(value ?? "", state.destinationCoin)),
              )
            else ...[

              const _SectionTitle( text: "pages.releases.category" ),

              if ( state.isLoadingCategories )
                const Center(child: CircularProgressIndicator())
              else if ( state.categoryOptions.isEmpty )
                Text(
                  FlutterI18n.translate(context, "pages.releases.no_categories"),
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else
                ReleaseCategoryPickerWidget(
                  categories: state.categoryOptions,
                  selected: state.category,
                  color: color,
                  onSelected: cubit.selectCategory,
                  coinBadgeOf: ( category ) {
                    final acronym = ReleaseFormReadyState.coinOfCategory(category).acronym;
                    return ( acronym == coin.acronym ) ? null : acronym;
                  },
                ),

              if ( state.needsCategoryAmount )
                _ConvertedAmountSection(
                  title: "pages.releases.category_amount",
                  controller: state.categoryAmountController,
                  coin: state.categoryCoin,
                  rate: state.categoryRate,
                  isLoading: state.isLoadingRate,
                  onEdited: cubit.onCategoryAmountEdited,
                  validateAmount: ( value ) => _translate(cubit.validateCategoryAmount(value ?? "", state.categoryCoin)),
                ),

              if ( type.isExpense ) ...[

                const _SectionTitle( text: "pages.releases.payment" ),

                _LockableSection(
                  isLocked: isLocked,
                  child: PaymentMethodChipsWidget(
                    paymentMethods: state.paymentMethods,
                    selected: state.paymentMethod,
                    color: color,
                    onSelected: cubit.selectPaymentMethod,
                  ),
                ),

              ],

              _SectionTitle( text: ( state.isCredit ) ? "pages.releases.card" : "pages.releases.${( type.isExpense ) ? "account" : "receive_in"}" ),

              if ( state.isCredit )
                _CardTile(card: state.card, onTap: ( state.cards.isEmpty || isLocked ) ? null : _chooseCard)
              else
                _AccountTile(
                  account: state.account,
                  onTap: ( state.accounts.isEmpty ) ? null : () => _chooseAccount(
                    title: "pages.releases.account",
                    options: state.accounts,
                    selected: state.account,
                    onSelected: cubit.selectAccount,
                  ),
                ),

            ],

            const _SectionTitle( text: "pages.releases.date" ),

            _LockableSection(
              isLocked: isLocked,
              child: ReleaseDateChipsWidget(
                selected: state.date,
                today: widget.today,
                color: color,
                onSelected: cubit.selectDate,
              ),
            ),

            const SizedBox(height: 16),

            if ( type.isInvestment && asset != null )
              InvestmentPreviewWidget(
                // A new asset or currency recreates the controllers: rebuild the listener.
                key: ValueKey(( asset.id, state.amountController, state.assetAmountController )),
                asset: asset,
                operation: state.operation,
                valueController: ( state.needsAssetAmount ) ? state.assetAmountController : state.amountController,
                quantityController: cubit.quantityController,
                assetCoin: state.assetCoin,
                color: color,
              ),

            ReleaseBalancePreviewWidget(
              type: type,
              operation: state.operation,
              amountController: state.amountController,
              coin: coin,
              color: color,
              account: state.account,
              card: ( state.isCredit ) ? state.card : null,
              restoredAmount: state.restoredAmount,
            ),

            DefaultButton(
              function: _submit,
              color: color,
              text: "pages.releases.btn.${( isEditing ) ? "update" : type.name}",
            ),

          ],
        ),
      ),
    );
  }
}

/// Dims [child] and ignores its taps when it is fixed (purchase of a closed invoice).
class _LockableSection extends StatelessWidget {
  final bool isLocked;
  final Widget child;
  const _LockableSection({ required this.isLocked, required this.child });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: isLocked,
      child: Opacity(
        opacity: ( isLocked ) ? 0.5 : 1,
        child: child,
      ),
    );
  }
}

class _TransferSection extends StatelessWidget {
  final ReleaseFormReadyState state;
  final ReleaseFormCubit cubit;
  final VoidCallback onChooseOrigin;
  final VoidCallback onChooseDestination;
  final FormFieldValidator<String> validateAmount;
  const _TransferSection({ required this.state, required this.cubit, required this.onChooseOrigin, required this.onChooseDestination, required this.validateAmount });

  @override
  Widget build(BuildContext context) {

    final CoinEntity destinationCoin = state.destinationCoin;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        const _SectionTitle( text: "pages.releases.origin" ),

        _AccountTile(account: state.account, onTap: ( state.accounts.isEmpty ) ? null : onChooseOrigin),

        const _SectionTitle( text: "pages.releases.destination" ),

        _AccountTile(account: state.destination, onTap: ( state.destinationOptions.isEmpty ) ? null : onChooseDestination),

        if ( state.needsDestinationAmount ) ...[

          const _SectionTitle( text: "pages.releases.destination_amount" ),

          TextFormField(
            key: ObjectKey(state.destinationAmountController),
            controller: state.destinationAmountController,
            keyboardType: TextInputType.number,
            validator: validateAmount,
            decoration: InputDecoration(
              helperText: FlutterI18n.translate(context, "pages.releases.destination_amount_info", translationParams: {
                "coin": destinationCoin.acronym,
              }),
              helperMaxLines: 2,
            ),
          ),

        ],

      ],
    );
  }
}

/// Value of the release in the currency of its category or asset, pre-filled by the quotation.
/// [title] is the i18n key of the field; the helper texts are `<title>_rate` and `<title>_no_rate`.
class _ConvertedAmountSection extends StatelessWidget {
  final String title;
  final MoneyMaskedTextController controller;
  final CoinEntity coin;
  final ExchangeRateEntity? rate;
  final bool isLoading;
  final VoidCallback onEdited;
  final FormFieldValidator<String> validateAmount;
  const _ConvertedAmountSection({
    required this.title,
    required this.controller,
    required this.coin,
    required this.rate,
    required this.isLoading,
    required this.onEdited,
    required this.validateAmount,
  });

  String _helperText( BuildContext context ) {
    final rate = this.rate;
    if ( rate == null ) {
      return FlutterI18n.translate(context, "${title}_no_rate", translationParams: {
        "coin": coin.acronym,
      });
    }

    return FlutterI18n.translate(context, "${title}_rate", translationParams: {
      "rate": QuoteFormatter.rateLabel(
        rate,
        leftSymbol: coin.symbol,
        thousandSeparator: coin.thousandSeparator,
        decimalSeparator: coin.decimalSeparator,
        decimalPlaces: coin.decimalPlaces,
      ),
      "time": DateFormat("HH:mm").format(rate.quotedAt.toLocal()),
    });
  }

  @override
  Widget build(BuildContext context) {

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        _SectionTitle( text: title ),

        if ( isLoading )
          const Center(child: CircularProgressIndicator())
        else
          Semantics(
            textField: true,
            label: FlutterI18n.translate(context, title),
            child: TextFormField(
              key: ObjectKey(controller),
              controller: controller,
              keyboardType: TextInputType.number,
              validator: validateAmount,
              onChanged: ( _ ) => onEdited(),
              decoration: InputDecoration(
                helperText: _helperText(context),
                helperMaxLines: 3,
              ),
            ),
          ),

      ],
    );
  }
}

/// Operation, asset, quantity, value in the currency of the asset and the account of an investment.
class _InvestmentSection extends StatelessWidget {
  final ReleaseFormReadyState state;
  final ReleaseFormCubit cubit;
  final Color color;
  final VoidCallback onChooseAsset;
  final VoidCallback onChooseAccount;
  final FormFieldValidator<String> validateQuantity;
  final FormFieldValidator<String> validateAssetAmount;
  const _InvestmentSection({
    required this.state,
    required this.cubit,
    required this.color,
    required this.onChooseAsset,
    required this.onChooseAccount,
    required this.validateQuantity,
    required this.validateAssetAmount,
  });

  @override
  Widget build(BuildContext context) {

    final asset = state.asset;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        OutlinedButton.icon(
          onPressed: () => Session.navigation.push(ReleasesPath().importBrokerageNote),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.receipt_long_outlined),
          label: Text(FlutterI18n.translate(context, "pages.brokerage_import.open")),
        ),

        const _SectionTitle( text: "pages.releases.operation" ),

        InvestmentOperationChipsWidget(
          selected: state.operation,
          color: color,
          onSelected: cubit.selectOperation,
        ),

        const _SectionTitle( text: "pages.releases.asset" ),

        ReleaseSelectorTileWidget(
          leading: AppIconWidget(icon: asset?.icon),
          title: asset?.name,
          subtitle: "pages.releases.invested",
          amount: asset?.amount ?? "",
          emptyText: "pages.releases.no_asset",
          onTap: ( state.assetOptions.isEmpty ) ? null : onChooseAsset,
        ),

        if ( state.hasQuantity ) ...[

          const _SectionTitle( text: "pages.releases.quantity" ),

          Semantics(
            textField: true,
            label: FlutterI18n.translate(context, "pages.releases.quantity"),
            child: TextFormField(
              controller: cubit.quantityController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: validateQuantity,
              decoration: InputDecoration(
                hintText: FlutterI18n.translate(context, "pages.releases.quantity_hint"),
                helperText: ( asset == null ) ? null : FlutterI18n.translate(context, "pages.releases.quantity_held", translationParams: {
                  "qtd": QuoteFormatter.quantity(asset.qtdStock),
                }),
              ),
            ),
          ),

        ],

        if ( state.needsAssetAmount )
          _ConvertedAmountSection(
            title: "pages.releases.asset_amount",
            controller: state.assetAmountController,
            coin: state.assetCoin,
            rate: state.assetRate,
            isLoading: state.isLoadingRate,
            onEdited: cubit.onAssetAmountEdited,
            validateAmount: validateAssetAmount,
          ),

        _SectionTitle( text: "pages.releases.investment_account.${state.operation.name}" ),

        _AccountTile(
          account: state.account,
          onTap: ( state.accountOptions.isEmpty ) ? null : onChooseAccount,
        ),

      ],
    );
  }
}

/// Invested value and, for an asset with quantity, the quantity held (e.g. "R$ 1.000,00 · 10").
String _assetPosition( BuildContext context, AccountEntity asset ) {
  final invested = "${FlutterI18n.translate(context, "pages.releases.invested")}: ${asset.amount}";
  if ( !asset.hasQtdStock ) {
    return invested;
  }

  return "$invested · ${FlutterI18n.translate(context, "pages.wallet.accounts.quantity", translationParams: {"qtd": QuoteFormatter.quantity(asset.qtdStock)})}";
}

class _AccountTile extends StatelessWidget {
  final AccountEntity? account;
  final VoidCallback? onTap;
  const _AccountTile({ required this.account, this.onTap });

  @override
  Widget build(BuildContext context) {

    final account = this.account;

    return ReleaseSelectorTileWidget(
      leading: AppIconWidget(icon: account?.icon),
      title: account?.name,
      subtitle: "pages.releases.available_balance",
      amount: account?.amount ?? "",
      emptyText: "pages.releases.no_account",
      onTap: onTap,
    );
  }
}

class _CardTile extends StatelessWidget {
  final CardEntity? card;
  final VoidCallback? onTap;
  const _CardTile({ required this.card, this.onTap });

  @override
  Widget build(BuildContext context) {

    final card = this.card;

    return ReleaseSelectorTileWidget(
      leading: const Icon(Icons.credit_card),
      title: card?.name,
      subtitle: "pages.releases.available_limit",
      amount: card?.getAvailableAmount() ?? "",
      emptyText: "pages.releases.no_card",
      onTap: onTap,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle({ required this.text });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB( 4, 16, 0, 6 ),
      child: Text(
        FlutterI18n.translate(context, text),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
