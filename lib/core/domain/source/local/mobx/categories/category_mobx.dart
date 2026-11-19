import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/category_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart';
import 'package:ithring_vest/session.dart';
import 'package:mobx/mobx.dart';

part 'category_mobx.g.dart';

@lazySingleton
class CategoryMobx extends _CategoryMobx with _$CategoryMobx {
  CategoryMobx( super.categoryUseCase, super.financialHealthUseCase, super.quoteMobx );
}

abstract class _CategoryMobx with Store {

  final CategoryUseCase _categoryUseCase;
  final FinancialHealthUseCase _financialHealthUseCase;
  final QuoteMobx _quoteMobx;

  _CategoryMobx( this._categoryUseCase, this._financialHealthUseCase, this._quoteMobx );

  ObservableList<CategoryEntity> categoriesList = ObservableList();

  @observable
  bool isLoaded = false;

  @observable
  StoreResult? loadResult;

  /// Budget month (yyyy-MM, local) of the loaded categories. When the month turns with the app
  /// open, the list still belongs to the previous month until it is loaded again.
  @observable
  String loadedMonthKey = "";

  /// Monthly totals in minor units in the user's currency; other currencies enter converted by the
  /// quotation (or are left out without it).
  @computed
  CategoryTotals get totals => _financialHealthUseCase.categoryTotals(categoriesList, userCoinAcronym: Session.user.coinAcronym, quotes: _quoteMobx.snapshot);

  @computed
  int get revenueAmount => totals.revenue;

  @computed
  int get expenseAmount => totals.expenses;

  @action
  Future<void> getCategories({ bool forceRefresh = false }) async {
    if ( isLoaded && !forceRefresh ) {
      return;
    }

    // A new attempt clears the previous failure, so the page shows the loading state again.
    loadResult = null;
    final monthKey = _categoryUseCase.currentMonthKey;
    final response = await _categoryUseCase.getUserCategories();
    _applyCategories(response.fold(
      ( failure ) {
        loadResult = StoreFailure(failure.message);
        return null;
      },
      ( categories ) => categories,
    ), monthKey);
  }

  @action
  void _applyCategories( List<CategoryEntity>? categories, String monthKey ) {
    if ( categories == null ) {
      return;
    }

    categoriesList
      ..clear()
      ..addAll(categories);
    loadedMonthKey = monthKey;
    isLoaded = true;
  }

  /// Clears everything kept in memory (used on logout).
  @action
  void reset() {
    categoriesList.clear();
    isLoaded = false;
    loadResult = null;
    loadedMonthKey = "";
  }

}
