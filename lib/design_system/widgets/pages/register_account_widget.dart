import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/design_system/widgets/app_icon_widget.dart';
import 'package:ithring_vest/design_system/widgets/default_button.dart';
import 'package:ithring_vest/design_system/widgets/register_header_widget.dart';
import 'package:ithring_vest/design_system/widgets/status_switch_tile_widget.dart';
import 'package:ithring_vest/design_system/widgets/store_result_listener.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class RegisterAccountWidget extends StatefulWidget {
  final bool isRegister;

  /// Called after the account was saved (next register step, or closing the page).
  final VoidCallback? onSaved;
  const RegisterAccountWidget({ super.key, this.isRegister = false, this.onSaved });

  @override
  State<RegisterAccountWidget> createState() => _RegisterAccountWidgetState();
}

class _RegisterAccountWidgetState extends State<RegisterAccountWidget> {

  final _accountMobx = getIt<AccountMobx>();
  final _formKey = GlobalKey<FormState>();

  bool get isRegister => widget.isRegister;

  Widget _buildTypeAccountGrid() {
    if ( _accountMobx.typeAccountList.isEmpty ) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _accountMobx.typeAccountList.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemBuilder: (context, index) {

          final typeAccount = _accountMobx.typeAccountList[index];
          final borderColor = typeAccount.isSelected ? theme.primaryColor : theme.colorScheme.tertiary.withValues(alpha: 0.3);
          final bgColor = typeAccount.isSelected ? theme.primaryColor.withValues(alpha:0.08) : theme.scaffoldBackgroundColor;

          return GestureDetector(
            onTap: () => _accountMobx.toggleTypeAccountSelection( typeAccount ),
            child: Stack(
              fit: StackFit.expand,
              children: [

                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor, width: 2),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [

                      Padding(
                        padding: const EdgeInsets.only( bottom: 10 ),
                        child: SizedBox(
                          height: 32,
                          width: 32,
                          child: Center(
                            child: IconTheme(
                              data: IconThemeData(
                                color: ( typeAccount.isSelected )
                                    ? theme.scaffoldBackgroundColor
                                    : theme.colorScheme.secondary,
                                size: 28,
                              ),
                              child: AppIconWidget(icon: typeAccount.icon),
                            ),
                          ),
                        ),
                      ),

                      Flexible(
                        child: Text(
                          FlutterI18n.translate(context, typeAccount.name),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: ( typeAccount.isSelected )
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),

                    ],
                  ),
                ),

                if ( typeAccount.isSelected )
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.primaryColor,
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.check,
                        size: 14,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),

              ],
            ),
          );
        },
      ),
    );
  }
  
  void _submit() {
    if ( !( _formKey.currentState?.validate() ?? false ) ) {
      return showError("toast.error.invalid_fields_red_validations");
    }

    _accountMobx.validateAndRegisterAccount(isRegister);
  }

  @override
  Widget build(BuildContext context) {

    final theme = Theme.of(context);

    return StoreResultListener(
      select: () => _accountMobx.result,
      onSuccess: ( _ ) => widget.onSaved?.call(),
      child: SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Visibility(
              visible: isRegister,
              child: RegisterHeaderWidget(
                step: 4,
                title: "pages.login.register_account.welcome",
                subtitle: "pages.login.register_account.subtitle",
              ),
            ),

            Observer(
              builder: (context) {

                return Visibility(
                  visible: !isRegister && _accountMobx.isUpdating,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Padding(
                        padding: const EdgeInsets.fromLTRB( 12, 0, 0, 5 ),
                        child: Text(
                          FlutterI18n.translate(context, "pages.wallet.accounts.status_account"),
                          style: theme.textTheme.titleLarge,
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.only( bottom: 12 ),
                        child: StatusSwitchTileWidget(
                          isActive: !_accountMobx.isBlocked,
                          activeTitle: "pages.wallet.accounts.active_account_title",
                          activeSubtitle: "pages.wallet.accounts.active_account_subtitle",
                          inactiveTitle: "pages.wallet.accounts.inactive_account_title",
                          inactiveSubtitle: "pages.wallet.accounts.inactive_account_subtitle",
                          onChanged: (value) => _accountMobx.setIsBlocked(value: !value),
                        ),
                      ),

                    ],
                  ),
                );

              },
            ),

            Observer(
              builder: (context) => Visibility(
              visible: !isRegister && !_accountMobx.isUpdating,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Padding(
                    padding: const EdgeInsets.only( left: 12, bottom: 5 ),
                    child: Row(
                      children: [

                        Padding(
                          padding: const EdgeInsets.only( right: 10 ),
                          child: FaIcon(
                            FontAwesomeIcons.codeBranch,
                            color: theme.primaryColor,
                            size: 16,
                          ),
                        ),

                        Text(
                          FlutterI18n.translate(context, "fields.father_account.label"),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                      ],
                    ),
                  ),

                  Observer(
                    builder: (context) {

                      return PopupMenuButton<AccountEntity>(
                        initialValue: _accountMobx.fatherAccount,
                        onSelected: ( account ) => _accountMobx.setFatherAccount(account.id, account: account),
                        tooltip: FlutterI18n.translate(context, "fields.father_account.label"),
                        enabled: !_accountMobx.isUpdating,
                        child: Card(
                          elevation: 0,
                          color: theme.inputDecorationTheme.fillColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: theme.inputDecorationTheme.border!.borderSide.copyWith(
                              color: theme.primaryColor,
                            ),
                          ),
                          child: ListTile(
                            visualDensity: VisualDensity.compact,
                            leading: AppIconWidget(
                              icon: _accountMobx.fatherAccount.icon,
                              fallback: Icons.do_not_disturb_alt_outlined,
                            ),
                            title: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [

                                Text(
                                  FlutterI18n.translate(context, _accountMobx.fatherAccount.name),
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

                          return [

                            PopupMenuItem<AccountEntity>(
                              value: const AccountEntity.empty(),
                              child: ListTile(
                                visualDensity: VisualDensity.compact,
                                leading: const Icon(Icons.do_not_disturb_alt_outlined),
                                title: Text(
                                  FlutterI18n.translate(context, "fields.father_account.hint"),
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),

                            for ( final account in _accountMobx.fatherOptions )
                              PopupMenuItem<AccountEntity>(
                                value: account,
                                child: ListTile(
                                  visualDensity: VisualDensity.compact,
                                  leading: AppIconWidget(icon: account.icon),
                                  title: Text(
                                    FlutterI18n.translate(context, account.name),
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),

                          ];

                        },
                      );

                    },
                  ),

                  Padding(
                    padding: const EdgeInsets.only( left: 10, top: 5 ),
                    child: Text(
                      FlutterI18n.translate(context, "fields.father_account.obs"),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),

                  Divider(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    height: 25,
                  ),

                ],
              ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.only( left: 12, bottom: 5 ),
              child: Text(
                FlutterI18n.translate(context, "fields.account_name.label"),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            Observer(
              builder: (context) {

                return TextFormField(
                  controller: _accountMobx.nameController,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) => Session.fieldsValidation.validateNameAccount(value ?? ""),
                  enabled: !_accountMobx.isUpdating,
                  decoration: InputDecoration(
                    hintText: FlutterI18n.translate(context, "fields.account_name.hint"),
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
                );

              },
            ),

            Padding(
              padding: const EdgeInsets.symmetric( vertical: 10 ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Padding(
                    padding: const EdgeInsets.only( left: 10, bottom: 5 ),
                    child: Text(
                      FlutterI18n.translate(context, "pages.login.register_account.coin"),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  Observer(
                    builder: (context) {

                      // The currency of an existing balance cannot be changed (it would need a conversion).
                      return PopupMenuButton<CoinEntity>(
                        enabled: !_accountMobx.isUpdating,
                        initialValue: _accountMobx.defaultCoin,
                        onSelected: _accountMobx.setDefaultCoin,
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
                                  "${_accountMobx.defaultCoin.acronym} - ${FlutterI18n.translate(context, _accountMobx.defaultCoin.name)}",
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

                          return _accountMobx.coins.map(( coin ) {
                            return PopupMenuItem<CoinEntity>(
                              value: coin,
                              child: Text(
                                "${coin.acronym} - ${FlutterI18n.translate(context, coin.name)}",
                              ),
                            );
                          }).toList();

                        },
                      );

                    },
                  ),

                ],
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Padding(
                  padding: const EdgeInsets.only( left: 12, bottom: 5 ),
                  child: Text(
                    FlutterI18n.translate(context, "fields.balance_account.label"),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Observer(
                  builder: (context) {

                    return TextFormField(
                      controller: _accountMobx.amountController,
                      keyboardType: TextInputType.number,
                      validator: (value) => Session.fieldsValidation.validateAmount(
                        value ?? "",
                        thousandSeparator: _accountMobx.defaultCoin.thousandSeparator,
                        decimalSeparator: _accountMobx.defaultCoin.decimalSeparator,
                      ),
                      textInputAction: ( _accountMobx.account.isInvestmentAccount )
                        ? TextInputAction.next
                        : TextInputAction.done,
                      decoration: InputDecoration(
                        hintText: _accountMobx.amountController.text,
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
                    );

                  },
                ),

              ],
            ),

            Observer(
              builder: (context) {

                return Visibility(
                  visible: !_accountMobx.isUpdating,
                  child: Column(
                    children: [

                      Padding(
                        padding: const EdgeInsets.symmetric( horizontal: 14, vertical: 12 ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            FlutterI18n.translate(context, "pages.login.register_account.type_account"),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      Observer(
                        builder: ( builder ) {

                          return _buildTypeAccountGrid();

                        },
                      ),

                    ],
                  ),
                );

              }
            ),

            Observer(
              builder: (context) {

                return Visibility(
                  visible: _accountMobx.account.isInvestmentAccount && _accountMobx.account.hasQtdStock,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Padding(
                        padding: const EdgeInsets.only( left: 12, top: 10, bottom: 5 ),
                        child: Text(
                          FlutterI18n.translate(context, "fields.qtd_stock.label"),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      Observer(
                        builder: (context) {

                          return TextFormField(
                            controller: _accountMobx.qtdStockController,
                            keyboardType: TextInputType.number,
                            textInputAction: _accountMobx.account.hasRate
                            ? TextInputAction.next
                            : TextInputAction.done,
                            decoration: InputDecoration(
                              hintText: _accountMobx.qtdStockController.text,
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
                          );

                        },
                      ),

                    ],
                  ),
                );

              },
            ),

            Observer(
              builder: (context) {

                return Visibility(
                  visible: _accountMobx.account.hasRate,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Padding(
                        padding: const EdgeInsets.only( left: 12, top: 10, bottom: 5 ),
                        child: Text(
                          FlutterI18n.translate(context, "fields.rate.label"),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      Observer(
                        builder: (context) {

                          return TextFormField(
                            controller: _accountMobx.rateController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            decoration: InputDecoration(
                              hintText: _accountMobx.rateController.text,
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
                          );

                        },
                      ),

                    ],
                  ),
                );

              },
            ),

            Observer(
              builder: (context) {

                return DefaultButton(
                  function: _submit,
                  text: ( isRegister )
                  ? "shared.btn_continue"
                  : "pages.wallet.accounts.${_accountMobx.isUpdating ? "upd_account" : "register_account"}",
                );

              },
            ),

          ],
        ),
      ),
      ),
    );
  }
}
