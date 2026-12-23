import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/data/repositories/brokerage_note_repo.dart';
import 'package:ithring_vest/core/data/repositories/monthly_summary_repo.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_batch.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_import_plan.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/usecases/brokerage_note_calculator.dart';
import 'package:ithring_vest/core/domain/usecases/investment_calculator.dart';
import 'package:ithring_vest/session.dart';

/// Import of the brokerage notes: reads the notes of a PDF and saves a reviewed note as
/// investment releases, creating the assets that do not exist yet.
@injectable
class BrokerageNoteUseCase {
  final BrokerageNoteRepo _repo;
  final MonthlySummaryRepo _summaryRepo;
  final AppClock _clock;
  BrokerageNoteUseCase( this._repo, this._summaryRepo, this._clock );

  /// Writes of a transaction are limited (500): each operation writes a release and may create an
  /// asset, so a note has at most this many operations.
  static const int maxOperations = 150;

  static final RegExp _tickerPattern = RegExp(r'^[A-Z0-9][A-Z0-9.\-]{0,19}$');

  Future<Either<Failure, List<BrokerageNoteEntity>>> readNotes( Uint8List bytes, { String? password } ) {
    return _repo.readNotes(bytes, password: password);
  }

  /// Tickers typed in previous imports, by security (suggestions for the review).
  Future<Map<String, String>> getTickers() => _repo.getTickers();

  /// Validates the reviewed note and saves it; the tickers typed for the securities are kept as
  /// suggestions for the next imports.
  Future<Either<Failure, void>> importNote( BrokerageImportPlan plan ) async {
    final error = _validate(plan);
    if ( error != null ) {
      return left(BusinessRuleFailure(error));
    }

    final batch = _batchOf(plan);
    if ( batch == null ) {
      return left(BusinessRuleFailure("toast.error.brokerage_note_position"));
    }

    await _invalidatePastMonth(plan.note);
    final result = await _repo.importNote(batch);
    if ( result.isRight() ) {
      await _repo.saveTickers({
        for ( final item in plan.items )
          if ( item.operation.ticker.isEmpty ) item.operation.security: item.normalizedTicker,
      });
    }

    return result;
  }

  /// i18n key of the problem with the review, or null when it can be imported.
  String? validateItem( BrokerageImportItem item, String coinAcronym ) {
    if ( !_tickerPattern.hasMatch(item.normalizedTicker) ) {
      return "validations.invalid.brokerage_ticker";
    }

    final asset = item.asset;
    if ( asset != null ) {
      final isValidAsset = asset.isInvestmentAccount && !asset.isBlocked && asset.coinAcronym == coinAcronym;
      return isValidAsset ? null : "validations.invalid.brokerage_asset";
    }

    final type = item.type;
    if ( type == null || !type.isInvestmentAccount || ( type.cryptoTicker ?? "" ).isNotEmpty ) {
      return "validations.required.brokerage_asset_type";
    }

    return null;
  }

  String? _validate( BrokerageImportPlan plan ) {
    final note = plan.note;
    if ( note.hasUnsupportedOperations ) {
      return "toast.error.brokerage_note_unsupported";
    }

    if ( !note.isBalanced ) {
      return "toast.error.brokerage_note_unbalanced";
    }

    if ( note.operations.length > maxOperations || plan.items.length != note.operations.length ) {
      return "toast.error.brokerage_note_too_large";
    }

    final account = plan.settlementAccount;
    if ( account == null || account.isInvestmentAccount || account.isBlocked || account.coinAcronym != note.coinAcronym ) {
      return "validations.required.brokerage_settlement_account";
    }

    final father = plan.father;
    if ( father != null && ( father.isChild || father.isBlocked ) ) {
      return "validations.invalid.brokerage_father";
    }

    for ( final item in plan.items ) {
      final error = validateItem(item, note.coinAcronym);
      if ( error != null ) {
        return error;
      }
    }

    return null;
  }

  /// Assets, releases and fees of the note; null when an operation would sell more than the
  /// position (checked again inside the transaction with the current values).
  BrokerageImportBatch? _batchOf( BrokerageImportPlan plan ) {
    final note = plan.note;
    final account = plan.settlementAccount;
    if ( account == null ) {
      return null;
    }

    final coin = _coinOf(account);
    final fees = BrokerageNoteCalculator.allocateFees(note.operations, note.feesAmount);
    final date = DateTime(note.tradeDate.year, note.tradeDate.month, note.tradeDate.day, 12);

    // One asset per ticker, shared by all the operations of the ticker.
    final newAssets = <String, AccountEntity>{};
    for ( final item in plan.items ) {
      final type = item.type;
      if ( item.isNewAsset && type != null ) {
        newAssets.putIfAbsent(item.normalizedTicker, () => AccountEntity.createAccount(
          item.normalizedTicker,
          Session.coinFormatter.intToCoin(0, leftSymbol: coin.symbol, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator, decimalPlaces: coin.decimalPlaces),
          coin,
          type,
          father: plan.father?.id ?? "",
          ticker: item.normalizedTicker,
          id: Session.utils.getRandomString(20),
        ));
      }
    }

    final positions = <String, InvestmentPosition>{};
    final releases = <ReleaseEntity>[];
    final items = <BrokerageImportItem>[];
    final releaseFees = <int>[];
    for ( final index in BrokerageNoteCalculator.applyOrder(plan.items) ) {
      final item = plan.items[index];
      final operation = item.operation;
      final asset = item.asset ?? newAssets[item.normalizedTicker];
      if ( asset == null ) {
        return null;
      }

      final amount = BrokerageNoteCalculator.operationAmount(operation, fees[index]);
      final quantity = asset.hasQtdStock ? operation.quantity : 0.0;
      final position = InvestmentCalculator.apply(
        operation: operation.operation,
        position: positions[asset.id] ?? InvestmentPosition(amount: asset.amountInCents, quantity: asset.qtdStock),
        value: amount,
        quantity: quantity,
        hasQuantity: asset.hasQtdStock,
      );
      if ( amount <= 0 || position == null ) {
        return null;
      }
      positions[asset.id] = position;

      releases.add(ReleaseEntity(
        id: Session.utils.getRandomString(20),
        type: ReleaseTypeEnum.investment,
        description: _descriptionOf(item.normalizedTicker, note),
        amount: amount,
        date: date,
        coin: coin,
        accountId: account.id,
        operation: operation.operation,
        assetAccountId: asset.id,
        assetAmount: amount,
        assetCoin: coin,
        quantity: quantity,
        brokerageNoteId: note.id,
        isDayTrade: operation.isDayTrade,
      ));
      items.add(item);
      releaseFees.add(fees[index]);
    }

    return BrokerageImportBatch(
      note: note,
      settlementAccount: account,
      newAssets: newAssets.values.toList(),
      releases: releases,
      items: items,
      fees: releaseFees,
    );
  }

  /// A note dated in a past month changes the investments of that month in the analysis, so its
  /// cached summary is discarded (before saving, as in the releases).
  Future<void> _invalidatePastMonth( BrokerageNoteEntity note ) async {
    final monthKey = ReleaseEntity.monthKeyOf(note.tradeDate);
    if ( monthKey == ReleaseEntity.monthKeyOf(_clock.now()) ) {
      return;
    }

    await _summaryRepo.deleteMonth(monthKey);
  }

  /// "PETR4 · Rico 138771925", within the limit of the description.
  String _descriptionOf( String ticker, BrokerageNoteEntity note ) {
    final description = [ticker, note.brokerName, note.number].where((part) => part.isNotEmpty).join(" ").replaceFirst(" ", " · ");
    return ( description.length > 100 ) ? description.substring(0, 100) : description;
  }

  static CoinEntity _coinOf( AccountEntity account ) {
    final acronym = account.coinAcronym ?? "";
    return CoinEntity(
      name: "coins.$acronym",
      acronym: acronym,
      symbol: account.coinSymbol ?? "",
      thousandSeparator: account.thousandSeparator ?? "",
      decimalSeparator: account.decimalSeparator ?? "",
      decimalPlaces: account.decimalPlaces,
    );
  }
}
