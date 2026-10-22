import 'package:flutter/material.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/design_system/widgets/pages/register_credit_card_widget.dart';
import 'package:ithring_vest/design_system/widgets/verify_connection_widget.dart';

class CreateUpdCreditCardPage extends StatefulWidget {
  final CardEntity? card;
  const CreateUpdCreditCardPage({ super.key, this.card });

  @override
  State<CreateUpdCreditCardPage> createState() => _CreateUpdCreditCardPageState();
}

class _CreateUpdCreditCardPageState extends State<CreateUpdCreditCardPage> {

  final _cardMobx = getIt<CardMobx>();

  @override
  void initState() {
    _cardMobx.setCardData(value: widget.card);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return VerifyConnectionWidget(
      popFunction: _cardMobx.clearCreateCardFields,
      isLoading: _cardMobx.isLoading,
      keyAppBar: "pages.wallet.credit_card.${widget.card != null ? "upd_card" : "register_card"}",
      child: RegisterCreditCardWidget(),
    );
  }
}
