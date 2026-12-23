import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/invoice_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_data_loader.dart';

part 'release_detail_state.dart';

/// Detail of a release: the names of what it uses, what can be done with it and the deletion.
@injectable
class ReleaseDetailCubit extends Cubit<ReleaseDetailState> {
  final ReleaseUseCase _releaseUseCase;
  final InvoiceUseCase _invoiceUseCase;
  final CategoryUseCase _categoryUseCase;
  final ReleaseFormDataLoader _dataLoader;
  ReleaseDetailCubit(
    this._releaseUseCase,
    this._invoiceUseCase,
    this._categoryUseCase,
    this._dataLoader,
  ) : super( const ReleaseDetailInitialState() );

  Future<void> load( ReleaseEntity release ) async {
    emit(const ReleaseDetailLoadingState());

    final isOtherMonth = release.type.hasCategory && release.monthKey != _categoryUseCase.currentMonthKey;
    final ( data, locked, monthCategories ) = await (
      _dataLoader.load(),
      _invoiceUseCase.isLocked(release),
      isOtherMonth ? _categoryUseCase.getUserCategories(monthKey: release.monthKey) : Future<Either<Failure, List<CategoryEntity>>?>.value(),
    ).wait;

    if ( isClosed ) {
      return;
    }

    final failureMessage = data.failureMessage
        ?? locked.fold<String?>(( failure ) => failure.message, ( _ ) => null)
        ?? monthCategories?.fold<String?>(( failure ) => failure.message, ( _ ) => null);
    if ( failureMessage != null ) {
      return emit(ReleaseDetailErrorState(failureMessage));
    }

    final categories = monthCategories?.getOrElse(( _ ) => const []) ?? data.categories;
    final accountNames = { for ( final item in data.accounts ) item.id: item.name };
    final activeCards = { for ( final item in data.cards ) if ( item.isActive ) item.id: item.name };

    final isActive = ( release.isCredit ? activeCards.containsKey(release.cardId) : accountNames.containsKey(release.accountId) )
        && ( !release.type.isTransfer || accountNames.containsKey(release.destinationAccountId) );

    emit(ReleaseDetailReadyState(
      release: release,
      access: _accessOf(release, isActive: isActive, isLocked: locked.getOrElse(( _ ) => true)),
      accountName: accountNames[release.accountId],
      cardName: data.cards.where((item) => item.id == release.cardId).firstOrNull?.name,
      destinationName: accountNames[release.type.isInvestment ? release.assetAccountId : release.destinationAccountId],
      categoryName: categories.where((item) => item.id == release.categoryId).firstOrNull?.name,
      paymentMethodName: data.paymentMethods.where((item) => item.id == release.paymentMethodId).firstOrNull?.name,
    ));
  }

  static ReleaseDetailAccess _accessOf( ReleaseEntity release, { required bool isActive, required bool isLocked } ) {
    if ( release.type.isCardPayment ) {
      return ReleaseDetailAccess.cardPayment;
    }

    if ( release.type.isInvestment ) {
      return ReleaseDetailAccess.investment;
    }

    if ( !isActive ) {
      return ReleaseDetailAccess.inactive;
    }

    return isLocked ? ReleaseDetailAccess.invoiceClosed : ReleaseDetailAccess.full;
  }

  Future<void> delete() async {
    final current = state;
    if ( current is! ReleaseDetailReadyState || current.isDeleting || !current.access.canDelete ) {
      return;
    }

    emit(current.copyWith(isDeleting: true));
    final response = await _releaseUseCase.deleteRelease(current.release);
    if ( isClosed ) {
      return;
    }

    response.fold(
      ( failure ) {
        emit(ReleaseDetailMessageState(failure.message));
        emit(current);
      },
      ( _ ) => emit(const ReleaseDetailDeletedState()),
    );
  }
}
