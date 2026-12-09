import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/card_entity.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/entities/payment_method_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/payment_methods/payment_method_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';

/// Lists shown by the release form. [failureMessage] is the i18n key of the first list that could
/// not be loaded (that list comes empty).
typedef ReleaseFormData = ({
  List<AccountEntity> accounts,
  List<CardEntity> cards,
  List<CategoryEntity> categories,
  List<PaymentMethodEntity> paymentMethods,
  String? failureMessage,
});

/// Reads the lists of the release form from the global stores, so opening the form does not read
/// Firestore again: only what is not in memory yet is loaded (the dashboard already loads the
/// accounts and the categories of the month).
@injectable
class ReleaseFormDataLoader {
  final AccountMobx _accountMobx;
  final CardMobx _cardMobx;
  final CategoryMobx _categoryMobx;
  final PaymentMethodMobx _paymentMethodMobx;
  ReleaseFormDataLoader( this._accountMobx, this._cardMobx, this._categoryMobx, this._paymentMethodMobx );

  /// Same key as `ExceptionMapper.generalErrorKey` (the app layer does not import the data layer).
  static const String _generalErrorKey = "toast.error.general";

  Future<ReleaseFormData> load() async {
    await Future.wait([
      _accountMobx.getAccounts(),
      _cardMobx.getCards(),
      // The categories in memory belong to the previous month when it turned with the app open.
      _categoryMobx.getCategories(forceRefresh: _categoryMobx.isLoaded && !_categoryMobx.isCurrentMonth),
      _paymentMethodMobx.getPaymentMethods(),
    ]);

    String? failureMessage;
    List<T> loadedOr<T>( { required bool isLoaded, required StoreResult? loadResult, required List<T> Function() items } ) {
      if ( isLoaded ) {
        return items();
      }

      failureMessage ??= loadResult?.message ?? _generalErrorKey;
      return <T>[];
    }

    final accounts = loadedOr(isLoaded: _accountMobx.isLoaded, loadResult: _accountMobx.loadResult, items: () => _accountMobx.allAccounts);
    final cards = loadedOr(isLoaded: _cardMobx.isLoaded, loadResult: _cardMobx.loadResult, items: () => _cardMobx.cardsList.toList());
    // A failed refresh keeps the categories of the previous month: they are never shown.
    final categories = loadedOr(isLoaded: _categoryMobx.isCurrentMonth, loadResult: _categoryMobx.loadResult, items: () => _categoryMobx.categoriesList.toList());
    final paymentMethods = loadedOr(isLoaded: _paymentMethodMobx.isLoaded, loadResult: _paymentMethodMobx.loadResult, items: () => _paymentMethodMobx.paymentMethods.toList());

    return (
      accounts: accounts,
      cards: cards,
      categories: categories,
      paymentMethods: paymentMethods,
      failureMessage: failureMessage,
    );
  }
}
