import 'package:flutter/material.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:intl/intl.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart';
import 'package:ithring_vest/design_system/formatters/quote_formatter.dart';
import 'package:ithring_vest/design_system/style/release_type_style.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_cubit.dart';
import 'package:ithring_vest/modules/releases/app/widgets/coming_soon_action_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/payment_method_chips_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_amount_field_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_balance_preview_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_category_picker_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_date_chips_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_option.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_options_sheet.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_selector_tile_widget.dart';
import 'package:ithring_vest/modules/releases/app/widgets/release_type_tabs_widget.dart';

/// Form of a new release. The sections change with the kind (expense, revenue or transfer).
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

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            ReleaseTypeTabsWidget(
              selected: type,
              onSelected: cubit.selectType,
            ),

            const _SectionTitle( text: "pages.releases.amount" ),

            ReleaseAmountFieldWidget(
              // The mask belongs to the currency: a new controller rebuilds the field.
              key: ObjectKey(state.amountController),
              controller: state.amountController,
              color: color,
              semanticsLabel: FlutterI18n.translate(context, "pages.releases.amount"),
              validator: ( value ) => _translate(cubit.validateAmount(value ?? "", coin)),
              onChanged: ( _ ) => cubit.onAmountChanged(),
            ),

            if ( !type.isTransfer )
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

            if ( type.isTransfer )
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
                _CategoryAmountSection(
                  state: state,
                  cubit: cubit,
                  validateAmount: ( value ) => _translate(cubit.validateCategoryAmount(value ?? "", state.categoryCoin)),
                ),

              if ( type.isExpense ) ...[

                const _SectionTitle( text: "pages.releases.payment" ),

                PaymentMethodChipsWidget(
                  paymentMethods: state.paymentMethods,
                  selected: state.paymentMethod,
                  color: color,
                  onSelected: cubit.selectPaymentMethod,
                ),

              ],

              _SectionTitle( text: ( state.isCredit ) ? "pages.releases.card" : "pages.releases.${( type.isExpense ) ? "account" : "receive_in"}" ),

              if ( state.isCredit )
                _CardTile(card: state.card, onTap: ( state.cards.isEmpty ) ? null : _chooseCard)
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

            ReleaseDateChipsWidget(
              selected: state.date,
              today: widget.today,
              color: color,
              onSelected: cubit.selectDate,
            ),

            const SizedBox(height: 16),

            ReleaseBalancePreviewWidget(
              type: type,
              amountController: state.amountController,
              coin: coin,
              color: color,
              account: state.account,
              card: ( state.isCredit ) ? state.card : null,
            ),

            DefaultButton(
              function: _submit,
              color: color,
              text: "pages.releases.btn.${type.name}",
            ),

          ],
        ),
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

/// Value of an expense or revenue in the currency of its category, pre-filled by the quotation.
class _CategoryAmountSection extends StatelessWidget {
  final ReleaseFormReadyState state;
  final ReleaseFormCubit cubit;
  final FormFieldValidator<String> validateAmount;
  const _CategoryAmountSection({ required this.state, required this.cubit, required this.validateAmount });

  String _helperText( BuildContext context ) {
    final rate = state.categoryRate;
    final categoryCoin = state.categoryCoin;
    if ( rate == null ) {
      return FlutterI18n.translate(context, "pages.releases.category_amount_no_rate", translationParams: {
        "coin": categoryCoin.acronym,
      });
    }

    return FlutterI18n.translate(context, "pages.releases.category_amount_rate", translationParams: {
      "rate": QuoteFormatter.rateLabel(
        rate,
        leftSymbol: categoryCoin.symbol,
        thousandSeparator: categoryCoin.thousandSeparator,
        decimalSeparator: categoryCoin.decimalSeparator,
        decimalPlaces: categoryCoin.decimalPlaces,
      ),
      "time": DateFormat("HH:mm").format(rate.quotedAt.toLocal()),
    });
  }

  @override
  Widget build(BuildContext context) {

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        const _SectionTitle( text: "pages.releases.category_amount" ),

        if ( state.isLoadingCategoryRate )
          const Center(child: CircularProgressIndicator())
        else
          Semantics(
            textField: true,
            label: FlutterI18n.translate(context, "pages.releases.category_amount"),
            child: TextFormField(
              key: ObjectKey(state.categoryAmountController),
              controller: state.categoryAmountController,
              keyboardType: TextInputType.number,
              validator: validateAmount,
              onChanged: ( _ ) => cubit.onCategoryAmountEdited(),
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
