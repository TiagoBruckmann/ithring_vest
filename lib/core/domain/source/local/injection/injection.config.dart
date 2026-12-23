// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:cloud_firestore/cloud_firestore.dart' as _i974;
import 'package:firebase_auth/firebase_auth.dart' as _i59;
import 'package:flutter/services.dart' as _i281;
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:http/http.dart' as _i519;
import 'package:injectable/injectable.dart' as _i526;
import 'package:ithring_vest/core/data/datasource/account_data_source.dart'
    as _i459;
import 'package:ithring_vest/core/data/datasource/auth_data_source.dart'
    as _i975;
import 'package:ithring_vest/core/data/datasource/brokerage_note_data_source.dart'
    as _i417;
import 'package:ithring_vest/core/data/datasource/brokerage_ticker_local_data_source.dart'
    as _i1019;
import 'package:ithring_vest/core/data/datasource/card_data_source.dart'
    as _i390;
import 'package:ithring_vest/core/data/datasource/category_data_source.dart'
    as _i830;
import 'package:ithring_vest/core/data/datasource/coin_data_source.dart'
    as _i363;
import 'package:ithring_vest/core/data/datasource/financial_health_data_source.dart'
    as _i815;
import 'package:ithring_vest/core/data/datasource/goal_data_source.dart'
    as _i388;
import 'package:ithring_vest/core/data/datasource/invoice_data_source.dart'
    as _i927;
import 'package:ithring_vest/core/data/datasource/monthly_summary_local_data_source.dart'
    as _i991;
import 'package:ithring_vest/core/data/datasource/payment_method_data_source.dart'
    as _i466;
import 'package:ithring_vest/core/data/datasource/quote_data_source.dart'
    as _i698;
import 'package:ithring_vest/core/data/datasource/release_data_source.dart'
    as _i84;
import 'package:ithring_vest/core/data/datasource/release_note_data_source.dart'
    as _i306;
import 'package:ithring_vest/core/data/datasource/type_account_data_source.dart'
    as _i53;
import 'package:ithring_vest/core/data/datasource/user_data_source.dart'
    as _i787;
import 'package:ithring_vest/core/data/datasource/utils/firebase_utils.dart'
    as _i372;
import 'package:ithring_vest/core/data/repositories/account_repo.dart' as _i268;
import 'package:ithring_vest/core/data/repositories/auth_repo.dart' as _i471;
import 'package:ithring_vest/core/data/repositories/brokerage_note_repo.dart'
    as _i82;
import 'package:ithring_vest/core/data/repositories/card_repo.dart' as _i156;
import 'package:ithring_vest/core/data/repositories/category_repo.dart'
    as _i476;
import 'package:ithring_vest/core/data/repositories/coin_repo.dart' as _i812;
import 'package:ithring_vest/core/data/repositories/financial_health_repo.dart'
    as _i192;
import 'package:ithring_vest/core/data/repositories/goal_repo.dart' as _i893;
import 'package:ithring_vest/core/data/repositories/invoice_repo.dart' as _i162;
import 'package:ithring_vest/core/data/repositories/monthly_summary_repo.dart'
    as _i539;
import 'package:ithring_vest/core/data/repositories/payment_method_repo.dart'
    as _i282;
import 'package:ithring_vest/core/data/repositories/quote_repo.dart' as _i813;
import 'package:ithring_vest/core/data/repositories/release_note_repo.dart'
    as _i699;
import 'package:ithring_vest/core/data/repositories/release_repo.dart' as _i966;
import 'package:ithring_vest/core/data/repositories/type_account_repo.dart'
    as _i902;
import 'package:ithring_vest/core/data/repositories/user_repo.dart' as _i788;
import 'package:ithring_vest/core/domain/source/local/app_clock.dart' as _i729;
import 'package:ithring_vest/core/domain/source/local/app_info.dart' as _i583;
import 'package:ithring_vest/core/domain/source/local/document_picker.dart'
    as _i836;
import 'package:ithring_vest/core/domain/source/local/injection/module/external_module.dart'
    as _i399;
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart'
    as _i33;
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart'
    as _i242;
import 'package:ithring_vest/core/domain/source/local/mobx/categories/category_mobx.dart'
    as _i992;
import 'package:ithring_vest/core/domain/source/local/mobx/connection/connection_mobx.dart'
    as _i311;
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart'
    as _i712;
import 'package:ithring_vest/core/domain/source/local/mobx/goals/goal_mobx.dart'
    as _i914;
import 'package:ithring_vest/core/domain/source/local/mobx/payment_methods/payment_method_mobx.dart'
    as _i423;
import 'package:ithring_vest/core/domain/source/local/mobx/quote/quote_mobx.dart'
    as _i826;
import 'package:ithring_vest/core/domain/source/local/mobx/releases/release_mobx.dart'
    as _i35;
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart'
    as _i477;
import 'package:ithring_vest/core/domain/source/local/pdf_text_reader.dart'
    as _i625;
import 'package:ithring_vest/core/domain/usecases/account_aggregator.dart'
    as _i673;
import 'package:ithring_vest/core/domain/usecases/account_use_case.dart'
    as _i69;
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart'
    as _i58;
import 'package:ithring_vest/core/domain/usecases/auth_use_case.dart' as _i618;
import 'package:ithring_vest/core/domain/usecases/brokerage_note_use_case.dart'
    as _i545;
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart' as _i584;
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart'
    as _i999;
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart' as _i912;
import 'package:ithring_vest/core/domain/usecases/financial_health_history_use_case.dart'
    as _i430;
import 'package:ithring_vest/core/domain/usecases/financial_health_use_case.dart'
    as _i726;
import 'package:ithring_vest/core/domain/usecases/goal_use_case.dart' as _i80;
import 'package:ithring_vest/core/domain/usecases/invoice_use_case.dart'
    as _i591;
import 'package:ithring_vest/core/domain/usecases/payment_method_use_case.dart'
    as _i1043;
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart' as _i809;
import 'package:ithring_vest/core/domain/usecases/release_note_use_case.dart'
    as _i468;
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart'
    as _i402;
import 'package:ithring_vest/core/domain/usecases/type_account_use_case.dart'
    as _i527;
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart' as _i25;
import 'package:ithring_vest/modules/analysis/app/cubit/analysis_cubit.dart'
    as _i864;
import 'package:ithring_vest/modules/analysis/app/cubit/financial_strategy_cubit.dart'
    as _i276;
import 'package:ithring_vest/modules/auth/app/login/cubit/login_cubit.dart'
    as _i1023;
import 'package:ithring_vest/modules/auth/app/register/cubit/register_cubit.dart'
    as _i706;
import 'package:ithring_vest/modules/auth/app/splash/cubit/splash_cubit.dart'
    as _i814;
import 'package:ithring_vest/modules/categories/app/cubit/category_form_cubit.dart'
    as _i588;
import 'package:ithring_vest/modules/categories/app/cubit/goal_form_cubit.dart'
    as _i747;
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_cubit.dart'
    as _i487;
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_data_loader.dart'
    as _i464;
import 'package:ithring_vest/modules/releases/app/cubit/release_detail_cubit.dart'
    as _i511;
import 'package:ithring_vest/modules/releases/app/cubit/release_form_cubit.dart'
    as _i528;
import 'package:ithring_vest/modules/releases/app/cubit/release_form_data_loader.dart'
    as _i324;
import 'package:ithring_vest/modules/releases/app/cubit/release_list_cubit.dart'
    as _i719;
import 'package:ithring_vest/modules/settings/app/cubit/release_notes_cubit.dart'
    as _i203;
import 'package:ithring_vest/modules/settings/app/cubit/settings_cubit.dart'
    as _i98;

extension GetItInjectableX on _i174.GetIt {
// initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(
      this,
      environment,
      environmentFilter,
    );
    final externalModule = _$ExternalModule();
    gh.factory<_i673.AccountAggregator>(() => const _i673.AccountAggregator());
    gh.factory<_i726.FinancialHealthUseCase>(
        () => const _i726.FinancialHealthUseCase());
    gh.singleton<_i311.ConnectionMobx>(() => _i311.ConnectionMobx());
    gh.lazySingleton<_i729.AppClock>(() => const _i729.AppClock());
    gh.lazySingleton<_i583.AppInfo>(() => const _i583.AppInfo());
    gh.lazySingleton<_i836.DocumentPicker>(() => const _i836.DocumentPicker());
    gh.lazySingleton<_i974.FirebaseFirestore>(() => externalModule.firestore);
    gh.lazySingleton<_i59.FirebaseAuth>(() => externalModule.firebaseAuth);
    gh.lazySingleton<_i519.Client>(() => externalModule.httpClient);
    gh.lazySingleton<_i558.FlutterSecureStorage>(
        () => externalModule.secureStorage);
    gh.lazySingleton<_i281.AssetBundle>(() => externalModule.assetBundle);
    gh.lazySingleton<_i625.PdfTextReader>(() => const _i625.PdfTextReader());
    gh.factory<_i975.AuthDataSource>(() => _i975.AuthDataSourceImpl(
          gh<_i974.FirebaseFirestore>(),
          gh<_i59.FirebaseAuth>(),
        ));
    gh.factory<_i372.FirebaseUtils>(
        () => _i372.FirebaseUtilsImpl(gh<_i59.FirebaseAuth>()));
    gh.factory<_i927.InvoiceDataSource>(() => _i927.InvoiceDataSourceImpl(
          gh<_i974.FirebaseFirestore>(),
          gh<_i372.FirebaseUtils>(),
        ));
    gh.factory<_i417.BrokerageNoteDataSource>(
        () => _i417.BrokerageNoteDataSourceImpl(
              gh<_i974.FirebaseFirestore>(),
              gh<_i372.FirebaseUtils>(),
              gh<_i625.PdfTextReader>(),
            ));
    gh.factory<_i815.FinancialHealthDataSource>(
        () => _i815.FinancialHealthDataSourceImpl(
              gh<_i974.FirebaseFirestore>(),
              gh<_i372.FirebaseUtils>(),
            ));
    gh.factory<_i991.MonthlySummaryLocalDataSource>(
        () => _i991.MonthlySummaryLocalDataSourceImpl(
              gh<_i558.FlutterSecureStorage>(),
              gh<_i372.FirebaseUtils>(),
            ));
    gh.factory<_i84.ReleaseDataSource>(() => _i84.ReleaseDataSourceImpl(
          gh<_i974.FirebaseFirestore>(),
          gh<_i372.FirebaseUtils>(),
          gh<_i729.AppClock>(),
        ));
    gh.factory<_i53.TypeAccountDataSource>(
        () => _i53.TypeAccountDataSourceImpl(gh<_i974.FirebaseFirestore>()));
    gh.factory<_i539.MonthlySummaryRepo>(() => _i539.MonthlySummaryRepoImpl(
        gh<_i991.MonthlySummaryLocalDataSource>()));
    gh.factory<_i830.CategoryDataSource>(() => _i830.CategoryDataSourceImpl(
          gh<_i974.FirebaseFirestore>(),
          gh<_i372.FirebaseUtils>(),
          gh<_i729.AppClock>(),
        ));
    gh.factory<_i698.QuoteDataSource>(
        () => _i698.QuoteDataSourceImpl(gh<_i519.Client>()));
    gh.factory<_i306.ReleaseNoteDataSource>(
        () => _i306.ReleaseNoteDataSourceImpl(gh<_i281.AssetBundle>()));
    gh.factory<_i699.ReleaseNoteRepo>(
        () => _i699.ReleaseNoteRepoImpl(gh<_i306.ReleaseNoteDataSource>()));
    gh.factory<_i192.FinancialHealthRepo>(() =>
        _i192.FinancialHealthRepoImpl(gh<_i815.FinancialHealthDataSource>()));
    gh.factory<_i471.AuthRepo>(
        () => _i471.AuthRepoImpl(gh<_i975.AuthDataSource>()));
    gh.factory<_i363.CoinDataSource>(
        () => _i363.CoinDataSourceImpl(gh<_i974.FirebaseFirestore>()));
    gh.factory<_i466.PaymentMethodDataSource>(
        () => _i466.PaymentMethodDataSourceImpl(gh<_i974.FirebaseFirestore>()));
    gh.factory<_i468.ReleaseNoteUseCase>(
        () => _i468.ReleaseNoteUseCase(gh<_i699.ReleaseNoteRepo>()));
    gh.factory<_i966.ReleaseRepo>(
        () => _i966.ReleaseRepoImpl(gh<_i84.ReleaseDataSource>()));
    gh.factory<_i902.TypeAccountRepo>(
        () => _i902.TypeAccountRepoImpl(gh<_i53.TypeAccountDataSource>()));
    gh.factory<_i282.PaymentMethodRepo>(
        () => _i282.PaymentMethodRepoImpl(gh<_i466.PaymentMethodDataSource>()));
    gh.factory<_i1019.BrokerageTickerLocalDataSource>(
        () => _i1019.BrokerageTickerLocalDataSourceImpl(
              gh<_i558.FlutterSecureStorage>(),
              gh<_i372.FirebaseUtils>(),
            ));
    gh.factory<_i388.GoalDataSource>(() => _i388.GoalDataSourceImpl(
          gh<_i974.FirebaseFirestore>(),
          gh<_i372.FirebaseUtils>(),
        ));
    gh.factory<_i812.CoinRepo>(
        () => _i812.CoinRepoImpl(gh<_i363.CoinDataSource>()));
    gh.factory<_i787.UserDataSource>(() => _i787.UserDataSourceImpl(
          gh<_i974.FirebaseFirestore>(),
          gh<_i372.FirebaseUtils>(),
        ));
    gh.factory<_i813.QuoteRepo>(
        () => _i813.QuoteRepoImpl(gh<_i698.QuoteDataSource>()));
    gh.factory<_i459.AccountDataSource>(() => _i459.AccountDataSourceImpl(
          gh<_i974.FirebaseFirestore>(),
          gh<_i372.FirebaseUtils>(),
        ));
    gh.factory<_i203.ReleaseNotesCubit>(() => _i203.ReleaseNotesCubit(
          gh<_i468.ReleaseNoteUseCase>(),
          gh<_i583.AppInfo>(),
        ));
    gh.factory<_i527.TypeAccountUseCase>(
        () => _i527.TypeAccountUseCase(gh<_i902.TypeAccountRepo>()));
    gh.factory<_i162.InvoiceRepo>(
        () => _i162.InvoiceRepoImpl(gh<_i927.InvoiceDataSource>()));
    gh.factory<_i390.CardDataSource>(() => _i390.CardDataSourceImpl(
          gh<_i974.FirebaseFirestore>(),
          gh<_i372.FirebaseUtils>(),
        ));
    gh.factory<_i82.BrokerageNoteRepo>(() => _i82.BrokerageNoteRepoImpl(
          gh<_i417.BrokerageNoteDataSource>(),
          gh<_i1019.BrokerageTickerLocalDataSource>(),
        ));
    gh.factory<_i618.AuthUseCase>(() => _i618.AuthUseCase(
          gh<_i471.AuthRepo>(),
          gh<_i539.MonthlySummaryRepo>(),
          gh<_i82.BrokerageNoteRepo>(),
        ));
    gh.factory<_i476.CategoryRepo>(
        () => _i476.CategoryRepoImpl(gh<_i830.CategoryDataSource>()));
    gh.factory<_i268.AccountRepo>(
        () => _i268.AccountRepoImpl(gh<_i459.AccountDataSource>()));
    gh.factory<_i430.FinancialHealthHistoryUseCase>(
        () => _i430.FinancialHealthHistoryUseCase(
              gh<_i192.FinancialHealthRepo>(),
              gh<_i729.AppClock>(),
            ));
    gh.factory<_i788.UserRepo>(
        () => _i788.UserRepoImpl(gh<_i787.UserDataSource>()));
    gh.factory<_i912.CoinUseCase>(
        () => _i912.CoinUseCase(gh<_i812.CoinRepo>()));
    gh.factory<_i402.ReleaseUseCase>(() => _i402.ReleaseUseCase(
          gh<_i966.ReleaseRepo>(),
          gh<_i539.MonthlySummaryRepo>(),
          gh<_i729.AppClock>(),
        ));
    gh.factory<_i719.ReleaseListCubit>(() => _i719.ReleaseListCubit(
          gh<_i402.ReleaseUseCase>(),
          gh<_i729.AppClock>(),
        ));
    gh.factory<_i591.InvoiceUseCase>(() => _i591.InvoiceUseCase(
          gh<_i162.InvoiceRepo>(),
          gh<_i729.AppClock>(),
        ));
    gh.factory<_i1043.PaymentMethodUseCase>(
        () => _i1043.PaymentMethodUseCase(gh<_i282.PaymentMethodRepo>()));
    gh.factory<_i893.GoalRepo>(
        () => _i893.GoalRepoImpl(gh<_i388.GoalDataSource>()));
    gh.factory<_i999.CategoryUseCase>(() => _i999.CategoryUseCase(
          gh<_i476.CategoryRepo>(),
          gh<_i729.AppClock>(),
        ));
    gh.factory<_i809.QuoteUseCase>(
        () => _i809.QuoteUseCase(gh<_i813.QuoteRepo>()));
    gh.factory<_i156.CardRepo>(
        () => _i156.CardRepoImpl(gh<_i390.CardDataSource>()));
    gh.lazySingleton<_i423.PaymentMethodMobx>(
        () => _i423.PaymentMethodMobx(gh<_i1043.PaymentMethodUseCase>()));
    gh.factory<_i545.BrokerageNoteUseCase>(() => _i545.BrokerageNoteUseCase(
          gh<_i82.BrokerageNoteRepo>(),
          gh<_i539.MonthlySummaryRepo>(),
          gh<_i729.AppClock>(),
        ));
    gh.lazySingleton<_i35.ReleaseMobx>(
        () => _i35.ReleaseMobx(gh<_i402.ReleaseUseCase>()));
    gh.factory<_i25.UserUseCase>(() => _i25.UserUseCase(gh<_i788.UserRepo>()));
    gh.lazySingleton<_i826.QuoteMobx>(() => _i826.QuoteMobx(
          gh<_i809.QuoteUseCase>(),
          gh<_i729.AppClock>(),
        ));
    gh.factory<_i58.AnalysisUseCase>(() => _i58.AnalysisUseCase(
          gh<_i476.CategoryRepo>(),
          gh<_i966.ReleaseRepo>(),
          gh<_i539.MonthlySummaryRepo>(),
          gh<_i726.FinancialHealthUseCase>(),
          gh<_i809.QuoteUseCase>(),
          gh<_i729.AppClock>(),
        ));
    gh.factory<_i864.AnalysisCubit>(
        () => _i864.AnalysisCubit(gh<_i58.AnalysisUseCase>()));
    gh.factory<_i588.CategoryFormCubit>(() => _i588.CategoryFormCubit(
          gh<_i999.CategoryUseCase>(),
          gh<_i912.CoinUseCase>(),
        ));
    gh.factory<_i80.GoalUseCase>(() => _i80.GoalUseCase(
          gh<_i893.GoalRepo>(),
          gh<_i729.AppClock>(),
        ));
    gh.factory<_i69.AccountUseCase>(() => _i69.AccountUseCase(
          gh<_i268.AccountRepo>(),
          gh<_i156.CardRepo>(),
          gh<_i673.AccountAggregator>(),
        ));
    gh.factory<_i584.CardUseCase>(
        () => _i584.CardUseCase(gh<_i156.CardRepo>()));
    gh.lazySingleton<_i992.CategoryMobx>(() => _i992.CategoryMobx(
          gh<_i999.CategoryUseCase>(),
          gh<_i726.FinancialHealthUseCase>(),
          gh<_i826.QuoteMobx>(),
        ));
    gh.lazySingleton<_i914.GoalMobx>(
        () => _i914.GoalMobx(gh<_i80.GoalUseCase>()));
    gh.lazySingleton<_i33.AccountMobx>(() => _i33.AccountMobx(
          gh<_i69.AccountUseCase>(),
          gh<_i527.TypeAccountUseCase>(),
          gh<_i912.CoinUseCase>(),
          gh<_i673.AccountAggregator>(),
          gh<_i826.QuoteMobx>(),
        ));
    gh.factory<_i747.GoalFormCubit>(
        () => _i747.GoalFormCubit(gh<_i80.GoalUseCase>()));
    gh.lazySingleton<_i242.CardMobx>(() => _i242.CardMobx(
          gh<_i584.CardUseCase>(),
          gh<_i33.AccountMobx>(),
        ));
    gh.factory<_i464.BrokerageImportDataLoader>(
        () => _i464.BrokerageImportDataLoader(
              gh<_i33.AccountMobx>(),
              gh<_i527.TypeAccountUseCase>(),
            ));
    gh.lazySingleton<_i712.FinancialHealthMobx>(() => _i712.FinancialHealthMobx(
          gh<_i33.AccountMobx>(),
          gh<_i242.CardMobx>(),
          gh<_i992.CategoryMobx>(),
          gh<_i914.GoalMobx>(),
          gh<_i826.QuoteMobx>(),
          gh<_i58.AnalysisUseCase>(),
          gh<_i430.FinancialHealthHistoryUseCase>(),
        ));
    gh.factory<_i324.ReleaseFormDataLoader>(() => _i324.ReleaseFormDataLoader(
          gh<_i33.AccountMobx>(),
          gh<_i242.CardMobx>(),
          gh<_i992.CategoryMobx>(),
          gh<_i423.PaymentMethodMobx>(),
        ));
    gh.factory<_i487.BrokerageImportCubit>(() => _i487.BrokerageImportCubit(
          gh<_i545.BrokerageNoteUseCase>(),
          gh<_i464.BrokerageImportDataLoader>(),
          gh<_i836.DocumentPicker>(),
        ));
    gh.factory<_i511.ReleaseDetailCubit>(() => _i511.ReleaseDetailCubit(
          gh<_i402.ReleaseUseCase>(),
          gh<_i591.InvoiceUseCase>(),
          gh<_i999.CategoryUseCase>(),
          gh<_i324.ReleaseFormDataLoader>(),
        ));
    gh.lazySingleton<_i477.UserMobx>(() => _i477.UserMobx(
          gh<_i33.AccountMobx>(),
          gh<_i992.CategoryMobx>(),
          gh<_i242.CardMobx>(),
          gh<_i35.ReleaseMobx>(),
          gh<_i826.QuoteMobx>(),
          gh<_i423.PaymentMethodMobx>(),
          gh<_i914.GoalMobx>(),
          gh<_i712.FinancialHealthMobx>(),
          gh<_i618.AuthUseCase>(),
        ));
    gh.factory<_i706.RegisterCubit>(() => _i706.RegisterCubit(
          gh<_i999.CategoryUseCase>(),
          gh<_i618.AuthUseCase>(),
          gh<_i912.CoinUseCase>(),
          gh<_i25.UserUseCase>(),
          gh<_i477.UserMobx>(),
        ));
    gh.factory<_i528.ReleaseFormCubit>(() => _i528.ReleaseFormCubit(
          gh<_i402.ReleaseUseCase>(),
          gh<_i324.ReleaseFormDataLoader>(),
          gh<_i999.CategoryUseCase>(),
          gh<_i809.QuoteUseCase>(),
          gh<_i591.InvoiceUseCase>(),
          gh<_i729.AppClock>(),
        ));
    gh.factory<_i1023.LoginCubit>(() => _i1023.LoginCubit(
          gh<_i618.AuthUseCase>(),
          gh<_i477.UserMobx>(),
        ));
    gh.factory<_i814.SplashCubit>(() => _i814.SplashCubit(
          gh<_i618.AuthUseCase>(),
          gh<_i477.UserMobx>(),
        ));
    gh.factory<_i276.FinancialStrategyCubit>(() => _i276.FinancialStrategyCubit(
          gh<_i25.UserUseCase>(),
          gh<_i477.UserMobx>(),
        ));
    gh.factory<_i98.SettingsCubit>(() => _i98.SettingsCubit(
          gh<_i912.CoinUseCase>(),
          gh<_i25.UserUseCase>(),
          gh<_i477.UserMobx>(),
          gh<_i583.AppInfo>(),
        ));
    return this;
  }
}

class _$ExternalModule extends _i399.ExternalModule {}
