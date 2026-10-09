import 'package:flutter/material.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_credit_card_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';

class CreateUpdAccountPage extends StatefulWidget {
  final AccountEntity? account;
  const CreateUpdAccountPage({ super.key, required this.account });

  @override
  State<CreateUpdAccountPage> createState() => _CreateUpdAccountPageState();
}

class _CreateUpdAccountPageState extends State<CreateUpdAccountPage> {

  final _accountMobx = getIt<AccountMobx>();

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return VerifyConnectionWidget(
      // popFunction: _accountMobx.clearCreateCardFields,
      // isLoading: _cardMobx.isLoading,
      keyAppBar: "pages.wallet.accounts.${widget.account != null ? "upd_account" : "register_account"}",
      child: RegisterCreditCardWidget(),
    );
  }
}
