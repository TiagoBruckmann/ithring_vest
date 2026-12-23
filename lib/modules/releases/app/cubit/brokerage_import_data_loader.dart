import 'package:injectable/injectable.dart';
import 'package:ithring_vest/core/domain/entities/account_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/type_account_use_case.dart';

/// Lists of the review of a brokerage note. [failureMessage] is the i18n key of the first list that
/// could not be loaded.
typedef BrokerageImportData = ({
  List<AccountEntity> accounts,
  List<TypeAccountEntity> types,
  String? failureMessage,
});

/// Reads the accounts from the global store (Firestore only when they are not in memory yet) and
/// the account types an imported asset can have.
@injectable
class BrokerageImportDataLoader {
  final AccountMobx _accountMobx;
  final TypeAccountUseCase _typeAccountUseCase;
  BrokerageImportDataLoader( this._accountMobx, this._typeAccountUseCase );

  /// Same key as `ExceptionMapper.generalErrorKey` (the app layer does not import the data layer).
  static const String _generalErrorKey = "toast.error.general";

  Future<BrokerageImportData> load({ bool forceRefresh = false }) async {
    await _accountMobx.getAccounts(forceRefresh: forceRefresh);
    if ( !_accountMobx.isLoaded ) {
      return (accounts: const <AccountEntity>[], types: const <TypeAccountEntity>[], failureMessage: _accountMobx.loadResult?.message ?? _generalErrorKey);
    }

    final types = await _typeAccountUseCase.getAllTypeAccounts();
    return types.fold(
      ( failure ) => (accounts: const <AccountEntity>[], types: const <TypeAccountEntity>[], failureMessage: failure.message),
      ( types ) => (
        accounts: _accountMobx.allAccounts,
        // Crypto assets are not traded in a brokerage note.
        types: types.where((type) => type.isInvestmentAccount && ( type.cryptoTicker ?? "" ).isEmpty).toList(),
        failureMessage: null,
      ),
    );
  }
}
