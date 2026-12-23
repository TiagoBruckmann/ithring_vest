import 'dart:async';

import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/design_system/widgets/dialog_widget.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_account_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

class CreateUpdAccountPage extends StatefulWidget {
  final AccountEntity? account;
  const CreateUpdAccountPage({ super.key, required this.account });

  @override
  State<CreateUpdAccountPage> createState() => _CreateUpdAccountPageState();
}

class _CreateUpdAccountPageState extends State<CreateUpdAccountPage> {

  final _accountMobx = getIt<AccountMobx>();
  final _cardMobx = getIt<CardMobx>();

  @override
  void initState() {
    super.initState();
    _accountMobx.setAccountData(accountToUpd: widget.account);
  }

  /// Deactivating an account may block its cards, so the cards shown in the wallet are reloaded.
  void _onSaved() {
    unawaited(_cardMobx.getCards(forceRefresh: true));
    Session.navigation.pop();
  }

  Future<void> _confirmDelete( BuildContext context ) async {
    await showCustomDialog(
      showDefaultDialog(
        title: "modal.delete_account.title",
        body: Text(
          FlutterI18n.translate(context, "modal.delete_account.subtitle"),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        confirmFunction: () => _accountMobx.deleteAccount(widget.account),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Observer(
      builder: (context) {

        return VerifyConnectionWidget(
          popFunction: _accountMobx.clearFields,
          isLoading: _accountMobx.isLoading,
          keyAppBar: "pages.wallet.accounts.${widget.account != null ? "upd_account" : "register_account"}",
          actionWidgets: [

            if ( widget.account != null )
              IconButton(
                tooltip: FlutterI18n.translate(context, "modal.delete_account.title"),
                onPressed: () => _confirmDelete(context),
                icon: const Icon(
                  Icons.delete_outline,
                ),
              ),

          ],
          child: RegisterAccountWidget(
            onSaved: _onSaved,
          ),
        );

      }
    );
  }
}
