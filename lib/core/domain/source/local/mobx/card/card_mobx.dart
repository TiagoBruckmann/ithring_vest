import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/source/local/injection/injection.dart';
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart';
import 'package:ithring_vest/design_system/widgets/toast_widget.dart';
import 'package:mobx/mobx.dart';

part 'card_mobx.g.dart';

@lazySingleton
class CardMobx extends _CardMobx with _$CardMobx {}

abstract class _CardMobx with Store {

  final _cardUseCase = CardUseCase(getIt());

  ObservableList<CardEntity> cardsList = ObservableList();

  @action
  Future<void> getCards() async {

    if ( cardsList.isNotEmpty ) return;

    final response = await _cardUseCase.getCards();

    response.fold(
      ( failure ) => showError(failure.message),
      ( cards ) => cardsList.addAll(cards),
    );
  }

}
