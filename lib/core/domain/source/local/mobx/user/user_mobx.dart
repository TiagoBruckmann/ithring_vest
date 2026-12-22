import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/user_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/goals/goal_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/payment_methods/payment_method_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/core/domain/usecases/auth_use_case.dart';
import 'package:ithring_vest/session.dart';
import 'package:mobx/mobx.dart';

part 'user_mobx.g.dart';

@lazySingleton
class UserMobx extends _UserMobx with _$UserMobx {
  UserMobx( super.accountMobx, super.categoryMobx, super.cardMobx, super.releaseMobx, super.quoteMobx, super.paymentMethodMobx, super.goalMobx, super.financialHealthMobx, super.authUseCase );

  /// Greeting key for an hour of the day (0-23): 5-11 morning, 12-17 afternoon, otherwise evening.
  static String greetingForHour( int hour ) {
    if ( hour >= 5 && hour < 12 ) {
      return "morning";
    }

    if ( hour >= 12 && hour < 18 ) {
      return "afternoon";
    }

    return "evening";
  }
}

abstract class _UserMobx with Store {

  final AccountMobx _accountMobx;
  final CategoryMobx _categoryMobx;
  final CardMobx _cardMobx;
  final ReleaseMobx _releaseMobx;
  final QuoteMobx _quoteMobx;
  final PaymentMethodMobx _paymentMethodMobx;
  final GoalMobx _goalMobx;
  final FinancialHealthMobx _financialHealthMobx;
  final AuthUseCase _authUseCase;

  _UserMobx( this._accountMobx, this._categoryMobx, this._cardMobx, this._releaseMobx, this._quoteMobx, this._paymentMethodMobx, this._goalMobx, this._financialHealthMobx, this._authUseCase );

  @observable
  UserEntity user = UserEntity.empty();

  @observable
  String greeting = "morning";

  @observable
  StoreResult? result;

  @action
  void _getGreeting() {
    greeting = UserMobx.greetingForHour(DateTime.now().hour);
  }

  @action
  void setUser( UserEntity newUser ) {
    Session.crash.userConnected(newUser.id);
    Session.user = newUser;
    user = newUser;
    _getGreeting();
  }

  /// Loads what the dashboard and the financial health need, then the quotations they use
  /// (kept in memory for `QuoteMobx.ttl`, so this does not fetch them on every call).
  @action
  Future<void> loadUserData({ bool forceRefresh = false }) async {
    await Future.wait([
      _accountMobx.getAccounts(forceRefresh: forceRefresh),
      _categoryMobx.getCategories(forceRefresh: forceRefresh),
      _releaseMobx.getLastReleases(forceRefresh: forceRefresh),
      _cardMobx.getCards(forceRefresh: forceRefresh),
      _goalMobx.getGoals(forceRefresh: forceRefresh),
    ]);

    await _quoteMobx.loadQuotes(
      accounts: _accountMobx.allAccounts,
      categories: _categoryMobx.categoriesList,
      userCoinAcronym: user.coinAcronym,
      isRefresh: forceRefresh,
    );

    await _financialHealthMobx.load(user: user, forceRefresh: forceRefresh);
  }

  /// Local copy of the register step after it was saved in Firestore.
  @action
  void advanceRegisterStep() => setUser(user.advanceRegisterStep());

  /// Signs out and clears every user data kept in memory, so another user never sees it.
  @action
  Future<void> logout() async {
    final response = await _authUseCase.logout();
    response.fold(
      ( failure ) {
        result = StoreFailure(failure.message);
      },
      ( _ ) {
        reset();
        result = const StoreSuccess("");
      },
    );
  }

  /// Deletes the account after confirming the [password] and clears every user data in memory.
  @action
  Future<void> deleteAccount( String password ) async {
    final response = await _authUseCase.deleteAccount(password);
    response.fold(
      ( failure ) {
        result = StoreFailure(failure.message);
      },
      ( _ ) {
        reset();
        result = const StoreSuccess("toast.success.user_account_deleted");
      },
    );
  }

  @action
  void reset() {
    _accountMobx.reset();
    _categoryMobx.reset();
    _cardMobx.reset();
    _releaseMobx.reset();
    _quoteMobx.reset();
    _paymentMethodMobx.reset();
    _goalMobx.reset();
    _financialHealthMobx.reset();
    Session.user = UserEntity.empty();
    user = UserEntity.empty();
  }

}
