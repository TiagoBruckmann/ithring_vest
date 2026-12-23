import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/store_result.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_data_loader.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/domain_mocks.dart';
import '../../../../helpers/fixtures/account_fixtures.dart';
import '../../../../helpers/fixtures/brokerage_fixtures.dart';
import '../../../../helpers/fixtures/domain_fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockAccountMobx accountMobx;
  late MockTypeAccountUseCase typeAccountUseCase;
  late BrokerageImportDataLoader loader;

  final accounts = [buildAccount(id: "broker"), buildAsset()];
  final stock = buildInvestmentType();

  setUp( () {
    accountMobx = MockAccountMobx();
    typeAccountUseCase = MockTypeAccountUseCase();
    loader = BrokerageImportDataLoader(accountMobx, typeAccountUseCase);

    when(() => accountMobx.getAccounts(forceRefresh: any(named: "forceRefresh"))).thenAnswer((_) async {});
    when(() => accountMobx.isLoaded).thenReturn(true);
    when(() => accountMobx.allAccounts).thenReturn(accounts);
    when(() => typeAccountUseCase.getAllTypeAccounts()).thenAnswer((_) async => right(<TypeAccountEntity>[
      buildTypeAccount(),
      stock,
      buildInvestmentType(name: "default_type_account.bitcoin", cryptoTicker: "BTC"),
    ]));
  } );

  group( 'BrokerageImportDataLoader.load', () {
    test( 'should return the accounts and only the investment types that are not crypto', () async {
      // Act
      final data = await loader.load(forceRefresh: true);

      // Assert
      expect(data.accounts, accounts);
      expect(data.types, [stock]);
      expect(data.failureMessage, isNull);
      verify(() => accountMobx.getAccounts(forceRefresh: true)).called(1);
    } );

    test( 'should report the failure of the accounts', () async {
      // Arrange
      when(() => accountMobx.isLoaded).thenReturn(false);
      when(() => accountMobx.loadResult).thenReturn(const StoreFailure("toast.error.fail_get_accounts"));

      // Act
      final data = await loader.load();

      // Assert
      expect(data.failureMessage, "toast.error.fail_get_accounts");
      expect(data.accounts, isEmpty);
      verifyNever(() => typeAccountUseCase.getAllTypeAccounts());

      when(() => accountMobx.loadResult).thenReturn(null);
      expect(( await loader.load() ).failureMessage, "toast.error.general");
    } );

    test( 'should report the failure of the account types', () async {
      // Arrange
      when(() => typeAccountUseCase.getAllTypeAccounts()).thenAnswer((_) async => left(ServerFailure("toast.error.server")));

      // Act
      final data = await loader.load();

      // Assert
      expect(data.failureMessage, "toast.error.server");
      expect(data.types, isEmpty);
    } );
  } );
}
