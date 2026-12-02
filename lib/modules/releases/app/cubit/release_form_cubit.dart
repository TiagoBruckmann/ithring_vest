import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/coin_entity.dart';
import 'package:ithring_vest/core/domain/entities/exchange_rate_entity.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/entities/quote_request.dart';
import 'package:ithring_vest/core/domain/entities/quote_snapshot.dart';
import 'package:ithring_vest/core/domain/entities/release_entity.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';
import 'package:ithring_vest/core/domain/enums/release_type_enum.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/app_clock.dart';
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart';
import 'package:ithring_vest/core/domain/usecases/account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/investment_calculator.dart';
import 'package:ithring_vest/core/domain/usecases/payment_method_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart';
import 'package:ithring_vest/session.dart';

part 'release_form_state.dart';

/// Form of a new release (expense, revenue, transfer or investment).
@injectable
class ReleaseFormCubit extends Cubit<ReleaseFormState> {
  final ReleaseUseCase _releaseUseCase;
  final AccountUseCase _accountUseCase;
  final CardUseCase _cardUseCase;
  final CategoryUseCase _categoryUseCase;
  final PaymentMethodUseCase _paymentMethodUseCase;
  final QuoteUseCase _quoteUseCase;
  final AccountAggregator _aggregator;
  final AppClock _clock;
  ReleaseFormCubit(
    this._releaseUseCase,
    this._accountUseCase,
    this._cardUseCase,
    this._categoryUseCase,
    this._paymentMethodUseCase,
    this._quoteUseCase,
    this._aggregator,
    this._clock,
  ) : super(const ReleaseFormInitialState());

  /// Currency pairs already asked by the form (each one is fetched at most once).
  final Set<String> _askedPairs = {};

  final TextEditingController descriptionController = TextEditingController();

  /// Quantity bought or sold of an asset with quantity (shares, units, crypto).
  final TextEditingController quantityController = TextEditingController();

  /// Controllers replaced by a currency change; disposed only when the cubit closes, because the
  /// fields may still hold them until the next frame.
  final List<MoneyMaskedTextController> _moneyControllers = [];

  int _errorId = 0;

  @override
  void emit( ReleaseFormState state ) {
    if ( isClosed ) {
      return;
    }

    super.emit(state);
  }

  /// [quotes] are the quotations of the moment (`QuoteMobx.snapshot`), used to convert the value
  /// of a category in another currency.
  Future<void> load({ ReleaseTypeEnum type = ReleaseTypeEnum.expense, QuoteSnapshot quotes = const QuoteSnapshot.empty() }) async {
    emit(const ReleaseFormLoadingState());

    final ( accountsResponse, cardsResponse, categoriesResponse, methodsResponse ) = await (
      _accountUseCase.getUserAccounts(),
      _cardUseCase.getCards(),
      _categoryUseCase.getUserCategories(),
      _paymentMethodUseCase.getPaymentMethods(),
    ).wait;

    String? failureMessage;
    List<T> valueOr<T>( Either<Failure, List<T>> response ) {
      return response.fold(
        ( failure ) {
          failureMessage ??= failure.message;
          return <T>[];
        },
        ( items ) => items,
      );
    }

    final accounts = _aggregator.flatten(valueOr(accountsResponse));
    final cards = valueOr(cardsResponse).where((card) => card.isActive).toList();
    final categories = valueOr(categoriesResponse);
    final paymentMethods = valueOr(methodsResponse);

    final account = accounts.where((item) => item.isDefault).firstOrNull ?? accounts.firstOrNull;
    final coin = ReleaseFormReadyState.coinOfAccount(account);

    final ready = _normalize(
      ReleaseFormReadyState(
        type: type,
        date: _today(),
        accounts: accounts,
        cards: cards,
        categories: categories,
        paymentMethods: paymentMethods,
        account: account,
        paymentMethod: paymentMethods.firstOrNull,
        amountController: _moneyController(coin, 0),
        destinationAmountController: _moneyController(coin, 0),
        categoryAmountController: _moneyController(coin, 0),
        assetAmountController: _moneyController(coin, 0),
        quotes: quotes,
      ),
    );

    final message = failureMessage;
    if ( message != null ) {
      _fail(message, ready);
    } else {
      emit(ready);
    }

    _ensureRate();
  }

  void selectType( ReleaseTypeEnum type ) {
    _update(( current ) => current.copyWith(type: type));
  }

  void selectPaymentMethod( PaymentMethodEntity paymentMethod ) {
    _update(( current ) => current.copyWith(paymentMethod: () => paymentMethod));
  }

  void selectAccount( AccountEntity account ) {
    _update(( current ) => current.copyWith(account: () => account));
  }

  void selectCard( CardEntity card ) {
    _update(( current ) => current.copyWith(card: () => card));
  }

  void selectDestination( AccountEntity destination ) {
    _update(( current ) => current.copyWith(destination: () => destination));
  }

  void selectCategory( CategoryEntity category ) {
    _update(( current ) => current.copyWith(category: () => category));
  }

  void selectOperation( InvestmentOperationEnum operation ) {
    _update(( current ) => current.copyWith(operation: operation));
  }

  void selectAsset( AccountEntity asset ) {
    _update(( current ) => current.copyWith(asset: () => asset));
  }

  /// A date in another month loads the categories of that budget month. Future dates are a
  /// scheduled release (not available yet), so they are ignored.
  Future<void> selectDate( DateTime date ) async {
    final current = state;
    if ( current is! ReleaseFormReadyState || current.isSaving ) {
      return;
    }

    final day = DateTime(date.year, date.month, date.day);
    if ( day.isAfter(_today()) ) {
      return;
    }

    final monthKey = ReleaseEntity.monthKeyOf(day);
    if ( monthKey == ReleaseEntity.monthKeyOf(current.date) ) {
      return emit(current.copyWith(date: day));
    }

    emit(current.copyWith(date: day, isLoadingCategories: true));

    final response = await _categoryUseCase.getUserCategories(monthKey: monthKey);
    final loading = state;
    if ( loading is! ReleaseFormReadyState ) {
      return;
    }

    response.fold(
      ( failure ) => _fail(failure.message, _normalize(loading.copyWith(categories: const [], isLoadingCategories: false), previous: loading)),
      ( categories ) => emit(_normalize(loading.copyWith(categories: categories, isLoadingCategories: false), previous: loading)),
    );
    _ensureRate();
  }

  /// Called when the amount of the release changes: the converted values follow it until the
  /// user edits them.
  void onAmountChanged() {
    final current = state;
    if ( current is ReleaseFormReadyState ) {
      _prefillConverted(current);
    }
  }

  /// Called when the user types the value in the currency of the asset.
  void onAssetAmountEdited() {
    final current = state;
    if ( current is! ReleaseFormReadyState || current.isAssetAmountEdited ) {
      return;
    }

    emit(current.copyWith(isAssetAmountEdited: true));
  }

  /// i18n key of the problem with the quantity, or null when it is valid.
  String? validateQuantity( String value ) {
    return ( InvestmentCalculator.parseQuantity(value) == null ) ? "validations.invalid.release_quantity" : null;
  }

  /// i18n key of the problem with the value in the currency of the asset, or null when valid.
  String? validateAssetAmount( String value, CoinEntity coin ) {
    final error = validateAmount(value, coin);
    return ( error == "validations.invalid.release_amount" ) ? "validations.invalid.release_asset_amount" : error;
  }

  /// Called when the user types the category amount.
  void onCategoryAmountEdited() {
    final current = state;
    if ( current is! ReleaseFormReadyState || current.isCategoryAmountEdited ) {
      return;
    }

    emit(current.copyWith(isCategoryAmountEdited: true));
  }

  /// i18n key of the problem with the description, or null when it is valid.
  String? validateDescription( String value ) => _releaseUseCase.validateDescription(value);

  /// i18n key of the problem with a masked amount in [coin], or null when it is valid.
  String? validateAmount( String value, CoinEntity coin ) {
    if ( Session.coinFormatter.exceedsMaxAmount(value, thousandSeparator: coin.thousandSeparator, decimalSeparator: coin.decimalSeparator) ) {
      return "validations.invalid.amount_above_max";
    }

    if ( _toCents(value, coin) <= 0 ) {
      return "validations.invalid.release_amount";
    }

    return null;
  }

  /// i18n key of the problem with the value in the currency of the category, or null when valid.
  String? validateCategoryAmount( String value, CoinEntity coin ) {
    final error = validateAmount(value, coin);
    return ( error == "validations.invalid.release_amount" ) ? "validations.invalid.release_category_amount" : error;
  }

  /// The form must be validated by the UI before calling this method.
  Future<void> save() async {
    final current = state;
    if ( current is! ReleaseFormReadyState || current.isSaving || current.isLoadingCategories || current.isLoadingRate ) {
      return;
    }

    final release = _buildRelease(current);
    if ( release == null ) {
      return _fail(_missingSelectionKey(current), current);
    }

    emit(current.copyWith(isSaving: true));

    final response = await _releaseUseCase.createRelease(release, asset: current.asset);
    response.fold(
      ( failure ) => _fail(failure.message, current),
      ( _ ) => emit(ReleaseFormSuccessState("toast.success.release_created_${current.type.name}")),
    );
  }

  ReleaseEntity? _buildRelease( ReleaseFormReadyState form ) {
    final coin = form.coin;
    final amount = _toCents(form.amountController.text, coin);
    final date = _withCurrentTime(form.date);
    final description = descriptionController.text.trim();
    final categoryAmount = form.needsCategoryAmount ? _toCents(form.categoryAmountController.text, form.categoryCoin) : amount;

    switch ( form.type ) {
      case ReleaseTypeEnum.expense:
        final paymentMethod = form.paymentMethod;
        final category = form.category;
        final card = form.card;
        final account = form.account;
        if ( paymentMethod == null || category == null ) {
          return null;
        }

        if ( form.isCredit ? card == null : account == null ) {
          return null;
        }

        return ReleaseEntity(
          type: form.type,
          description: description,
          amount: amount,
          date: date,
          coin: coin,
          accountId: form.isCredit ? "" : account?.id ?? "",
          cardId: form.isCredit ? card?.id ?? "" : "",
          categoryId: category.id,
          categoryAmount: categoryAmount,
          categoryCoin: form.categoryCoin,
          paymentMethodId: paymentMethod.id,
        );

      case ReleaseTypeEnum.revenue:
        final account = form.account;
        final category = form.category;
        if ( account == null || category == null ) {
          return null;
        }

        return ReleaseEntity(
          type: form.type,
          description: description,
          amount: amount,
          date: date,
          coin: coin,
          accountId: account.id,
          categoryId: category.id,
          categoryAmount: categoryAmount,
          categoryCoin: form.categoryCoin,
        );

      case ReleaseTypeEnum.transfer:
        final account = form.account;
        final destination = form.destination;
        if ( account == null || destination == null ) {
          return null;
        }

        return ReleaseEntity(
          type: form.type,
          description: description,
          amount: amount,
          date: date,
          coin: coin,
          accountId: account.id,
          destinationAccountId: destination.id,
          destinationAmount: form.needsDestinationAmount ? _toCents(form.destinationAmountController.text, form.destinationCoin) : amount,
          destinationCoin: form.destinationCoin,
        );

      case ReleaseTypeEnum.investment:
        final account = form.account;
        final asset = form.asset;
        if ( account == null || asset == null ) {
          return null;
        }

        return ReleaseEntity(
          type: form.type,
          description: description,
          amount: amount,
          date: date,
          coin: coin,
          accountId: account.id,
          operation: form.operation,
          assetAccountId: asset.id,
          assetAmount: form.needsAssetAmount ? _toCents(form.assetAmountController.text, form.assetCoin) : amount,
          assetCoin: form.assetCoin,
          quantity: form.hasQuantity ? InvestmentCalculator.parseQuantity(quantityController.text) ?? 0 : 0,
        );
    }
  }

  /// i18n key of the first missing selection of the form.
  String _missingSelectionKey( ReleaseFormReadyState form ) {
    if ( form.type.isTransfer ) {
      return "validations.required.release_transfer_accounts";
    }

    if ( form.type.isInvestment ) {
      return ( form.asset == null ) ? "validations.required.release_asset" : "validations.required.release_account";
    }

    if ( form.type.isExpense && form.paymentMethod == null ) {
      return "validations.required.release_payment_method";
    }

    if ( form.isCredit && form.card == null ) {
      return "validations.required.release_card";
    }

    if ( !form.isCredit && form.account == null ) {
      return "validations.required.release_account";
    }

    return "validations.required.release_category";
  }

  void _update( ReleaseFormReadyState Function( ReleaseFormReadyState current ) change ) {
    final current = state;
    if ( current is! ReleaseFormReadyState || current.isSaving ) {
      return;
    }

    emit(_normalize(change(current), previous: current));
    _ensureRate();
  }

  /// Fetches the quotation of a category or asset in another currency when the quotations of the
  /// moment do not have the pair. A failure just leaves the pair without quotation (the user
  /// informs the value).
  void _ensureRate() {
    final current = state;
    if ( current is! ReleaseFormReadyState ) {
      return;
    }

    final target = current.conversionCoin;
    if ( target == null || current.quotes.rate(current.coin.acronym, target.acronym) != null ) {
      return;
    }

    final pair = ExchangeRateEntity.pairOf(current.coin.acronym, target.acronym);
    if ( _askedPairs.add(pair) ) {
      unawaited(_fetchRate(current, pair));
    }
  }

  Future<void> _fetchRate( ReleaseFormReadyState form, String pair ) async {
    emit(form.copyWith(isLoadingRate: true));

    final response = await _quoteUseCase.getQuotes(QuoteRequest(currencyPairs: { pair }), now: _clock.now());
    final current = state;
    if ( current is! ReleaseFormReadyState ) {
      return;
    }

    final fetched = response.getOrElse(( _ ) => const QuoteSnapshot.empty());
    final quotes = QuoteSnapshot(
      rates: [ ...current.quotes.rates, ...fetched.rates ],
      cryptoPrices: current.quotes.cryptoPrices,
      updatedAt: current.quotes.updatedAt ?? fetched.updatedAt,
    );

    final next = current.copyWith(quotes: quotes, isLoadingRate: false);
    emit(next);
    _prefillConverted(next);
  }

  /// Replaces the category and asset amounts by the converted values, unless the user already
  /// edited them.
  void _prefillConverted( ReleaseFormReadyState form ) {
    if ( form.needsCategoryAmount && !form.isCategoryAmountEdited ) {
      form.categoryAmountController.updateValue(Session.coinFormatter.intToDouble(_convertedAmount(form, form.categoryCoin)));
    }

    if ( form.needsAssetAmount && !form.isAssetAmountEdited ) {
      form.assetAmountController.updateValue(Session.coinFormatter.intToDouble(_convertedAmount(form, form.assetCoin)));
    }
  }

  /// Amount of the release converted to [target] (rounded half-even by the `QuoteConverter`);
  /// zero without quotation, so the user informs it.
  int _convertedAmount( ReleaseFormReadyState form, CoinEntity target ) {
    if ( target.acronym == form.coin.acronym ) {
      return 0;
    }

    final amount = _toCents(form.amountController.text, form.coin);
    return form.quotes.convert(amount, from: form.coin.acronym, to: target.acronym) ?? 0;
  }

  /// Keeps the selections consistent with the type, the payment method and the currency, and
  /// recreates the money masks when the currency changes (keeping the typed values).
  ReleaseFormReadyState _normalize( ReleaseFormReadyState form, { ReleaseFormReadyState? previous } ) {
    var next = form;

    if ( next.isCredit && next.card == null ) {
      next = next.copyWith(card: () => next.cards.firstOrNull);
    }

    // Compared by id: the accounts of the state carry runtime totals of the hierarchy.
    final destinationOptions = next.destinationOptions;
    final destinationId = next.destination?.id;
    if ( next.type.isTransfer && !destinationOptions.any((item) => item.id == destinationId) ) {
      next = next.copyWith(destination: () => destinationOptions.firstOrNull);
    }

    final categoryOptions = next.categoryOptions;
    if ( !categoryOptions.contains(next.category) ) {
      next = next.copyWith(category: () => categoryOptions.firstOrNull);
    }

    // An investment is paid by a common account (the default one first) and needs an asset.
    if ( next.type.isInvestment ) {
      final accountOptions = next.accountOptions;
      final accountId = next.account?.id;
      if ( !accountOptions.any((item) => item.id == accountId) ) {
        next = next.copyWith(account: () => accountOptions.where((item) => item.isDefault).firstOrNull ?? accountOptions.firstOrNull);
      }

      final assetOptions = next.assetOptions;
      final assetId = next.asset?.id;
      if ( !assetOptions.any((item) => item.id == assetId) ) {
        next = next.copyWith(asset: () => assetOptions.firstOrNull);
      }
    }

    if ( previous == null ) {
      return _resetAssetAmount(_resetCategoryAmount(next));
    }

    if ( previous.coin != next.coin ) {
      final value = _toCents(previous.amountController.text, previous.coin);
      next = next.copyWith(amountController: _moneyController(next.coin, value));
    }

    if ( previous.destinationCoin != next.destinationCoin ) {
      final value = _toCents(previous.destinationAmountController.text, previous.destinationCoin);
      next = next.copyWith(destinationAmountController: _moneyController(next.destinationCoin, value));
    }

    // Another category or currency: the typed value no longer applies, the conversion restarts.
    if ( previous.category != next.category || previous.coin != next.coin ) {
      next = _resetCategoryAmount(next);
    }

    // Same for another asset (compared by id: the accounts carry runtime totals).
    if ( previous.asset?.id != next.asset?.id || previous.coin != next.coin ) {
      next = _resetAssetAmount(next);
    }

    return next;
  }

  ReleaseFormReadyState _resetCategoryAmount( ReleaseFormReadyState form ) {
    return form.copyWith(
      categoryAmountController: _moneyController(form.categoryCoin, form.needsCategoryAmount ? _convertedAmount(form, form.categoryCoin) : 0),
      isCategoryAmountEdited: false,
    );
  }

  ReleaseFormReadyState _resetAssetAmount( ReleaseFormReadyState form ) {
    return form.copyWith(
      assetAmountController: _moneyController(form.assetCoin, form.needsAssetAmount ? _convertedAmount(form, form.assetCoin) : 0),
      isAssetAmountEdited: false,
    );
  }

  /// Shows [message] (see [ReleaseFormErrorState]) and goes back to the form.
  void _fail( String message, ReleaseFormReadyState form ) {
    emit(ReleaseFormErrorState(message: message, id: _errorId++));
    emit(form.copyWith(isSaving: false));
  }

  int _toCents( String value, CoinEntity coin ) {
    return Session.coinFormatter.maskToInt(
      value,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
    );
  }

  MoneyMaskedTextController _moneyController( CoinEntity coin, int valueInCents ) {
    final controller = Session.fieldsFormatter.moneyController(
      Session.coinFormatter.intToDouble(valueInCents),
      leftSymbol: coin.symbol,
      thousandSeparator: coin.thousandSeparator,
      decimalSeparator: coin.decimalSeparator,
      precision: coin.decimalPlaces,
    );
    _moneyControllers.add(controller);
    return controller;
  }

  DateTime _today() {
    final now = _clock.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// The chosen day with the current time, so the releases of a day keep the order they were made.
  DateTime _withCurrentTime( DateTime day ) {
    final now = _clock.now();
    return DateTime(day.year, day.month, day.day, now.hour, now.minute, now.second, now.millisecond);
  }

  @override
  Future<void> close() {
    descriptionController.dispose();
    quantityController.dispose();
    for ( final controller in _moneyControllers ) {
      controller.dispose();
    }

    return super.close();
  }

}
