import 'package:flutter/material.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/design_system/widgets/register_header_widget.dart';
import 'package:ithring_vest/design_system/widgets/store_result_listener.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/session.dart';

class RegisterCreditCardWidget extends StatefulWidget {
  final bool isRegister;

  /// Called after the card was saved (finish register, or closing the page).
  final VoidCallback? onSaved;

  /// Register only: skips the credit card step.
  final VoidCallback? onSkip;
  const RegisterCreditCardWidget({ super.key, this.isRegister = false, this.onSaved, this.onSkip });

  @override
  State<RegisterCreditCardWidget> createState() => _RegisterCreditCardWidgetState();
}

class _RegisterCreditCardWidgetState extends State<RegisterCreditCardWidget> {

  final _cardMobx = getIt<CardMobx>();
  final _formKey = GlobalKey<FormState>();

  bool get isRegister => widget.isRegister;

  void _submit() {
    if ( !( _formKey.currentState?.validate() ?? false ) ) {
      return showError("toast.error.invalid_fields_red_validations");
    }

    _cardMobx.validateAndRegisterCard(isRegister);
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return StoreResultListener(
      select: () => _cardMobx.result,
      onSuccess: ( _ ) => widget.onSaved?.call(),
      child: Observer(
      builder: (builder) {

        return SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Visibility(
                  visible: isRegister,
                  child: RegisterHeaderWidget(
                    step: 5,
                    title: "pages.login.register_card.welcome",
                    subtitle: "pages.login.register_card.subtitle",
                  ),
                ),

                Visibility(
                  visible: isRegister,
                  child: ListTile(
                    onTap: widget.onSkip,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: theme.colorScheme.tertiary.withValues(alpha: 0.3),
                      ),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.tertiary,
                      child: Icon(
                        Icons.keyboard_double_arrow_right,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      FlutterI18n.translate(context, "pages.login.register_card.skip_title"),
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      FlutterI18n.translate(context, "pages.login.register_card.skip_subtitle"),
                      style: theme.textTheme.bodyMedium,
                    ),
                    trailing: Icon(
                      Icons.keyboard_arrow_right,
                      size: 20,
                    ),
                  ),
                ),

                Visibility(
                  visible: !isRegister,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Padding(
                        padding: const EdgeInsets.fromLTRB( 12, 12, 0, 5 ),
                        child: Text(
                          FlutterI18n.translate(context, "pages.wallet.credit_card.status_card"),
                          style: theme.textTheme.titleLarge,
                        ),
                      ),

                      Container(
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: ( _cardMobx.isCardActive )
                              ? theme.primaryColor
                              : theme.colorScheme.error,
                          ),
                        ),
                        child: ListTile(
                          titleAlignment: ListTileTitleAlignment.top,
                          leading: Padding(
                            padding: const EdgeInsets.only( top: 5 ),
                            child: Icon(
                              ( _cardMobx.isCardActive )
                              ? Icons.check_circle
                              : Icons.lock_open_outlined,
                              color: ( _cardMobx.isCardActive )
                              ? theme.primaryColor
                              : theme.colorScheme.error,
                            ),
                          ),
                          title: Text(
                            FlutterI18n.translate(context, "pages.wallet.credit_card.${ _cardMobx.isCardActive ? "unblocked_card_title" : "blocked_card_title" }"),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: ( _cardMobx.isCardActive )
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.error,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            FlutterI18n.translate(context, "pages.wallet.credit_card.${ _cardMobx.isCardActive ? "unblocked_card_subtitle" : "blocked_card_subtitle" }"),
                            style: theme.textTheme.bodyMedium,
                          ),
                          trailing: Switch(
                            value: _cardMobx.isCardActive,
                            onChanged: (value) => _cardMobx.setIsActiveCard(),
                          ),
                        ),
                      ),

                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB( 12, 12, 0, 5 ),
                  child: Text(
                    FlutterI18n.translate(context, "fields.card_name.label"),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                TextFormField(
                  controller: _cardMobx.nameController,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) => Session.fieldsValidation.validateCardName(value ?? ""),
                  enabled: !_cardMobx.isUpdating,
                  decoration: InputDecoration(
                    hintText: FlutterI18n.translate(context, "fields.card_name.hint"),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: theme.inputDecorationTheme.errorBorder!.borderSide,
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB( 12, 12, 0, 5 ),
                  child: Text(
                    FlutterI18n.translate(context, "fields.credit_card_limit.label"),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                TextFormField(
                  controller: _cardMobx.limitController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  validator: (value) => Session.fieldsValidation.validateValueCreditCardLimit(
                    value ?? "",
                    thousandSeparator: _cardMobx.selectedAccount.thousandSeparator,
                    decimalSeparator: _cardMobx.selectedAccount.decimalSeparator,
                  ),
                  decoration: InputDecoration(
                    hintText: _cardMobx.limitController.text,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: theme.inputDecorationTheme.errorBorder!.borderSide,
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                Row(
                  spacing: 10,
                  children: [

                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          Padding(
                            padding: const EdgeInsets.only( left: 10, bottom: 5 ),
                            child: Text(
                              FlutterI18n.translate(context, "fields.closed_date.label"),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          PopupMenuButton<int>(
                            initialValue: _cardMobx.closedDate,
                            onSelected: _cardMobx.selectClosedDate,
                            child: Card(
                              elevation: 0,
                              color: theme.inputDecorationTheme.fillColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: theme.inputDecorationTheme.border!.borderSide,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [

                                    Text(
                                      _cardMobx.closedDate.toString(),
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),

                                    const SizedBox(width: 8),

                                    const Icon(
                                      Icons.keyboard_arrow_down,
                                    ),

                                  ],
                                ),
                              ),
                            ),
                            itemBuilder: (builder) {

                              return _cardMobx.getDaysList().map(( day ) {
                                return PopupMenuItem<int>(
                                  value: day,
                                  child: Text(
                                    day.toString(),
                                  ),
                                );
                              }).toList();

                            },
                          ),

                        ],
                      ),
                    ),

                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          Padding(
                            padding: const EdgeInsets.only( left: 10, bottom: 5 ),
                            child: Text(
                              FlutterI18n.translate(context, "fields.due_date.label"),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          PopupMenuButton<int>(
                            initialValue: _cardMobx.dueDate,
                            onSelected: _cardMobx.selectDueDate,
                            child: Card(
                              elevation: 0,
                              color: theme.inputDecorationTheme.fillColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: theme.inputDecorationTheme.border!.borderSide,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [

                                    Text(
                                      _cardMobx.dueDate.toString(),
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),

                                    const SizedBox(width: 8),

                                    const Icon(
                                      Icons.keyboard_arrow_down,
                                    ),

                                  ],
                                ),
                              ),
                            ),
                            itemBuilder: (builder) {

                              return _cardMobx.getDaysList().map(( day ) {
                                return PopupMenuItem<int>(
                                  value: day,
                                  child: Text(
                                    day.toString(),
                                  ),
                                );
                              }).toList();

                            },
                          ),

                        ],
                      ),
                    ),

                  ],
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB( 12, 12, 0, 5 ),
                  child: Text(
                    FlutterI18n.translate(context, "fields.linked_account.label"),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                PopupMenuButton<AccountEntity>(
                  enabled: _cardMobx.accountList.isNotEmpty && !_cardMobx.isUpdating,
                  initialValue: _cardMobx.selectedAccount,
                  onSelected: _cardMobx.selectAccount,
                  child: Card(
                    elevation: 0,
                    color: theme.inputDecorationTheme.fillColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: theme.inputDecorationTheme.border!.borderSide,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [

                          Text(
                            FlutterI18n.translate(context, _cardMobx.selectedAccount.name),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),

                          const SizedBox(width: 8),

                          const Icon(
                            Icons.keyboard_arrow_down,
                          ),

                        ],
                      ),
                    ),
                  ),
                  itemBuilder: (builder) {

                    return _cardMobx.accountList.map((account) {
                      return PopupMenuItem<AccountEntity>(
                        value: account,
                        child: Text(
                          "${account.name} (${account.coinAcronym ?? ""})",
                        ),
                      );
                    }).toList();

                  },
                ),

                DefaultButton(
                  function: () => _submit,
                  text: "pages.login.register_card.btn",
                ),

              ],
            ),
          ),
        );

      },
      ),
    );
  }
}
