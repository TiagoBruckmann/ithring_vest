import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/monthly_summary_repo.dart';
import 'package:ithring_vest/core/data/repositories/release_repo.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/usecases/investment_calculator.dart';
import 'package:ithring_vest/design_system/formatters/coin_formatter.dart';

@injectable
class ReleaseUseCase {
  final ReleaseRepo _repo;
  final MonthlySummaryRepo _summaryRepo;
  final AppClock _clock;
  ReleaseUseCase( this._repo, this._summaryRepo, this._clock );

  static const int descriptionMaxLength = 100;

  /// Releases shown in the dashboard ("last transactions").
  static const int lastReleasesLimit = 5;

  Future<Either<Failure, List<ReleaseEntity>>> getLastReleases() async {
    return _repo.getLastReleases(lastReleasesLimit);
  }

  /// Releases loaded per page in the releases list.
  static const int pageSize = 15;

  /// One page of the releases of the budget month of [month], most recent first. [after] is the
  /// last release already loaded (null for the first page).
  Future<Either<Failure, List<ReleaseEntity>>> getMonthReleases( DateTime month, { ReleaseEntity? after } ) async {
    return _repo.getMonthReleases(monthKey: ReleaseEntity.monthKeyOf(month), limit: pageSize, startAfter: after);
  }

  /// i18n key of the problem with the description, or null when it is valid.
  String? validateDescription( String value ) {
    final description = value.trim();
    if ( description.isEmpty || description.length > descriptionMaxLength ) {
      return "validations.invalid.release_description";
    }

    return null;
  }

  /// Validates the product rules and saves the release with its effects on the balances.
  /// An investment needs its [asset] (as loaded by the form) to validate the quantity sold; the
  /// position is validated again inside the transaction with the current values.
  Future<Either<Failure, ReleaseEntity>> createRelease( ReleaseEntity release, { AccountEntity? asset } ) async {
    final error = _validate(release, asset);
    if ( error != null ) {
      return left(BusinessRuleFailure(error));
    }

    await _invalidatePastMonth(release);
    return _repo.createRelease(release);
  }

  /// Replaces [previous] by [release]: the old effects are undone and the new ones applied together.
  /// The kind is fixed; investments and imported notes are not edited (product rule).
  Future<Either<Failure, void>> updateRelease( ReleaseEntity previous, ReleaseEntity release ) async {
    if ( !previous.type.isEditable || release.type != previous.type || release.id != previous.id ) {
      return left(BusinessRuleFailure("toast.error.release_not_editable"));
    }

    final error = _validate(release, null);
    if ( error != null ) {
      return left(BusinessRuleFailure(error));
    }

    await _invalidatePastMonth(previous);
    if ( release.monthKey != previous.monthKey ) {
      await _invalidatePastMonth(release);
    }

    return _repo.updateRelease(previous, release);
  }

  /// Deletes the release and undoes its effects on the balances.
  Future<Either<Failure, void>> deleteRelease( ReleaseEntity release ) async {
    if ( !release.type.isEditable ) {
      return left(BusinessRuleFailure("toast.error.release_not_editable"));
    }

    await _invalidatePastMonth(release);
    return _repo.deleteRelease(release);
  }

  /// An expense, revenue or investment dated in a past month changes the analysis of that month,
  /// so its cached summary is discarded and read again. Transfers are not in the analysis.
  /// Done before saving: if the release fails, the worst case is reading the month again; the
  /// opposite order could keep a stale month in the cache forever (refresh does not clear it).
  Future<void> _invalidatePastMonth( ReleaseEntity release ) async {
    if ( release.type.isTransfer || release.monthKey == ReleaseEntity.monthKeyOf(_clock.now()) ) {
      return;
    }

    await _summaryRepo.deleteMonth(release.monthKey);
  }

  String? _validate( ReleaseEntity release, AccountEntity? asset ) {
    final descriptionError = validateDescription(release.description);
    if ( descriptionError != null ) {
      return descriptionError;
    }

    if ( !_isValidAmount(release.amount) ) {
      return "validations.invalid.release_amount";
    }

    // A future date is a scheduled release, which is not available yet.
    if ( _day(release.date).isAfter(_day(_clock.now())) ) {
      return "validations.invalid.release_date";
    }

    return switch ( release.type ) {
      ReleaseTypeEnum.expense => _validateExpense(release),
      ReleaseTypeEnum.revenue => _validateRevenue(release),
      ReleaseTypeEnum.transfer => _validateTransfer(release),
      ReleaseTypeEnum.investment => _validateInvestment(release, asset),
      // Registered on the due date of the invoice, outside the app.
      ReleaseTypeEnum.cardPayment => "toast.error.release_not_editable",
    };
  }

  String? _validateInvestment( ReleaseEntity release, AccountEntity? asset ) {
    if ( release.accountId.trim().isEmpty ) {
      return "validations.required.release_account";
    }

    if ( asset == null || release.assetAccountId.trim().isEmpty || asset.id != release.assetAccountId || release.assetCoin == null ) {
      return "validations.required.release_asset";
    }

    // Only an active investment account is an asset.
    if ( !asset.isInvestmentAccount || asset.isBlocked ) {
      return "validations.required.release_asset";
    }

    if ( release.accountId == release.assetAccountId ) {
      return "validations.invalid.release_same_account";
    }

    // In the same currency the asset receives the amount itself; in another one, the value
    // converted by the quotation (or informed by the user).
    final isValidAssetAmount = release.isCrossCurrencyAsset
        ? _isValidAmount(release.assetAmount)
        : release.assetAmount == release.amount;
    if ( !isValidAssetAmount ) {
      return "validations.invalid.release_asset_amount";
    }

    // Without the quantity there is no average price, so the cost of the sale is unknown: the user
    // informs the quantity held first.
    if ( release.operation.isSell && asset.hasQtdStock && asset.qtdStock <= 0 && asset.amountInCents > 0 ) {
      return "validations.invalid.release_sell_without_quantity";
    }

    if ( asset.hasQtdStock && release.quantity <= 0 ) {
      return "validations.invalid.release_quantity";
    }

    final position = InvestmentCalculator.apply(
      operation: release.operation,
      position: InvestmentPosition(amount: asset.amountInCents, quantity: asset.qtdStock),
      value: release.assetAmount,
      quantity: release.quantity,
      hasQuantity: asset.hasQtdStock,
    );

    if ( position == null ) {
      // A sale above the position; a purchase only fails above the ceiling of the invested value.
      return release.operation.isSell ? "validations.invalid.release_sell_above_position" : "validations.invalid.release_asset_amount";
    }

    return null;
  }

  String? _validateExpense( ReleaseEntity release ) {
    if ( release.paymentMethodId.trim().isEmpty ) {
      return "validations.required.release_payment_method";
    }

    if ( release.cardId.trim().isEmpty && release.accountId.trim().isEmpty ) {
      return "validations.required.release_account";
    }

    return _requireCategory(release);
  }

  String? _validateRevenue( ReleaseEntity release ) {
    if ( release.accountId.trim().isEmpty ) {
      return "validations.required.release_account";
    }

    return _requireCategory(release);
  }

  String? _validateTransfer( ReleaseEntity release ) {
    if ( release.accountId.trim().isEmpty || release.destinationAccountId.trim().isEmpty ) {
      return "validations.required.release_transfer_accounts";
    }

    if ( release.accountId == release.destinationAccountId ) {
      return "validations.invalid.release_same_account";
    }

    if ( !_isValidAmount(release.destinationAmount) ) {
      return "validations.invalid.release_destination_amount";
    }

    return null;
  }

  String? _requireCategory( ReleaseEntity release ) {
    if ( release.categoryId.trim().isEmpty || release.categoryCoin == null ) {
      return "validations.required.release_category";
    }

    // In the same currency the category receives the amount itself; in another one, the value
    // converted by the quotation (or informed by the user).
    final isValid = release.isCrossCurrencyCategory
        ? _isValidAmount(release.categoryAmount)
        : release.categoryAmount == release.amount;

    return isValid ? null : "validations.invalid.release_category_amount";
  }

  bool _isValidAmount( int amount ) => amount > 0 && amount <= CoinFormatter.maxAmountInCents;

  DateTime _day( DateTime value ) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}
