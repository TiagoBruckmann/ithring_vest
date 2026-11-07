import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/datasource/card_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception_mapper.dart';
import 'package:ithring_vest/core/data/model/card_model.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';

abstract class CardRepo {
  Future<Either<Failure, List<CardEntity>>> getCards();
  Future<Either<Failure, CardEntity>> createCard( CardEntity card, { Map<String, dynamic>? userStatus } );
  Future<Either<Failure, void>> updateCard( Map<String, dynamic> card );
  Future<Either<Failure, void>> deleteCard( String cardId );
}

@Injectable(as: CardRepo)
class CardRepoImpl extends CardRepo {
  final CardDataSource _dataSource;
  CardRepoImpl( this._dataSource );

  @override
  Future<Either<Failure, List<CardEntity>>> getCards() async {
    try {
      final result = await _dataSource.getCards();
      return right(result);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, CardEntity>> createCard( CardEntity card, { Map<String, dynamic>? userStatus } ) async {
    try {
      final cardModel = CardModel.fromEntity(card);
      await _dataSource.createCard(cardModel, userStatus: userStatus);
      return right(cardModel);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> updateCard( Map<String, dynamic> card ) async {
    try {
      await _dataSource.updateCard(card);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> deleteCard( String cardId ) async {
    try {
      await _dataSource.deleteCard(cardId);
      return right(null);
    } catch (e) {
      return left(ExceptionMapper.toFailure(e));
    }
  }

}
