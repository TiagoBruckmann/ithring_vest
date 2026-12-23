import 'package:ithring_vest/core/data/datasource/account_data_source.dart';
import 'package:ithring_vest/core/data/datasource/auth_data_source.dart';
import 'package:ithring_vest/core/data/datasource/brokerage_note_data_source.dart';
import 'package:ithring_vest/core/data/datasource/brokerage_ticker_local_data_source.dart';
import 'package:ithring_vest/core/data/datasource/card_data_source.dart';
import 'package:ithring_vest/core/data/datasource/category_data_source.dart';
import 'package:ithring_vest/core/data/datasource/financial_health_data_source.dart';
import 'package:ithring_vest/core/data/datasource/goal_data_source.dart';
import 'package:ithring_vest/core/data/datasource/invoice_data_source.dart';
import 'package:ithring_vest/core/data/datasource/monthly_summary_local_data_source.dart';
import 'package:ithring_vest/core/data/datasource/payment_method_data_source.dart';
import 'package:ithring_vest/core/data/datasource/quote_data_source.dart';
import 'package:ithring_vest/core/data/datasource/release_data_source.dart';
import 'package:ithring_vest/core/data/datasource/release_note_data_source.dart';
import 'package:ithring_vest/core/data/repositories/account_repo.dart';
import 'package:ithring_vest/core/data/repositories/auth_repo.dart';
import 'package:ithring_vest/core/data/repositories/brokerage_note_repo.dart';
import 'package:ithring_vest/core/data/repositories/card_repo.dart';
import 'package:ithring_vest/core/data/repositories/category_repo.dart';
import 'package:ithring_vest/core/data/repositories/financial_health_repo.dart';
import 'package:ithring_vest/core/data/repositories/goal_repo.dart';
import 'package:ithring_vest/core/data/repositories/invoice_repo.dart';
import 'package:ithring_vest/core/data/repositories/monthly_summary_repo.dart';
import 'package:ithring_vest/core/data/repositories/payment_method_repo.dart';
import 'package:ithring_vest/core/data/repositories/quote_repo.dart';
import 'package:ithring_vest/core/data/repositories/release_note_repo.dart';
import 'package:ithring_vest/core/data/repositories/release_repo.dart';
import 'package:ithring_vest/core/data/repositories/user_repo.dart';
import 'package:ithring_vest/core/domain/source/local/app_info.dart';
import 'package:ithring_vest/core/domain/source/local/document_picker.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/financial_health/financial_health_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/goals/goal_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/payment_methods/payment_method_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/pdf_text_reader.dart';
import 'package:ithring_vest/core/domain/usecases/account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/auth_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/brokerage_note_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_history_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/goal_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/invoice_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/payment_method_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/quote_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/release_note_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/type_account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart';
import 'package:ithring_vest/modules/releases/app/cubit/brokerage_import_data_loader.dart';
import 'package:ithring_vest/modules/releases/app/cubit/release_form_data_loader.dart';
import 'package:mocktail/mocktail.dart';

class MockAccountDataSource extends Mock implements AccountDataSource {}

class MockCardDataSource extends Mock implements CardDataSource {}

class MockCategoryDataSource extends Mock implements CategoryDataSource {}

class MockAuthDataSource extends Mock implements AuthDataSource {}

class MockAccountRepo extends Mock implements AccountRepo {}

class MockCardRepo extends Mock implements CardRepo {}

class MockCategoryRepo extends Mock implements CategoryRepo {}

class MockAuthRepo extends Mock implements AuthRepo {}

class MockUserRepo extends Mock implements UserRepo {}

class MockAuthUseCase extends Mock implements AuthUseCase {}

class MockCategoryUseCase extends Mock implements CategoryUseCase {}

class MockCoinUseCase extends Mock implements CoinUseCase {}

class MockUserUseCase extends Mock implements UserUseCase {}

class MockUserMobx extends Mock implements UserMobx {}

class MockAccountUseCase extends Mock implements AccountUseCase {}

class MockTypeAccountUseCase extends Mock implements TypeAccountUseCase {}

class MockCardMobx extends Mock implements CardMobx {}

class MockReleaseDataSource extends Mock implements ReleaseDataSource {}

class MockPaymentMethodDataSource extends Mock implements PaymentMethodDataSource {}

class MockReleaseRepo extends Mock implements ReleaseRepo {}

class MockPaymentMethodRepo extends Mock implements PaymentMethodRepo {}

class MockReleaseUseCase extends Mock implements ReleaseUseCase {}

class MockInvoiceDataSource extends Mock implements InvoiceDataSource {}

class MockInvoiceRepo extends Mock implements InvoiceRepo {}

class MockInvoiceUseCase extends Mock implements InvoiceUseCase {}

class MockPaymentMethodUseCase extends Mock implements PaymentMethodUseCase {}

class MockMonthlySummaryLocalDataSource extends Mock implements MonthlySummaryLocalDataSource {}

class MockMonthlySummaryRepo extends Mock implements MonthlySummaryRepo {}

class MockAnalysisUseCase extends Mock implements AnalysisUseCase {}

class MockQuoteDataSource extends Mock implements QuoteDataSource {}

class MockQuoteRepo extends Mock implements QuoteRepo {}

class MockQuoteUseCase extends Mock implements QuoteUseCase {}

class MockReleaseFormDataLoader extends Mock implements ReleaseFormDataLoader {}

class MockPaymentMethodMobx extends Mock implements PaymentMethodMobx {}

class MockGoalDataSource extends Mock implements GoalDataSource {}

class MockGoalRepo extends Mock implements GoalRepo {}

class MockGoalUseCase extends Mock implements GoalUseCase {}

class MockGoalMobx extends Mock implements GoalMobx {}

class MockFinancialHealthDataSource extends Mock implements FinancialHealthDataSource {}

class MockFinancialHealthRepo extends Mock implements FinancialHealthRepo {}

class MockFinancialHealthHistoryUseCase extends Mock implements FinancialHealthHistoryUseCase {}

class MockFinancialHealthMobx extends Mock implements FinancialHealthMobx {}

class MockAppInfo extends Mock implements AppInfo {}

class MockReleaseNoteUseCase extends Mock implements ReleaseNoteUseCase {}

class MockReleaseNoteRepo extends Mock implements ReleaseNoteRepo {}

class MockReleaseNoteDataSource extends Mock implements ReleaseNoteDataSource {}

class MockBrokerageNoteDataSource extends Mock implements BrokerageNoteDataSource {}

class MockBrokerageTickerLocalDataSource extends Mock implements BrokerageTickerLocalDataSource {}

class MockBrokerageNoteRepo extends Mock implements BrokerageNoteRepo {}

class MockBrokerageNoteUseCase extends Mock implements BrokerageNoteUseCase {}

class MockPdfTextReader extends Mock implements PdfTextReader {}

class MockDocumentPicker extends Mock implements DocumentPicker {}

class MockBrokerageImportDataLoader extends Mock implements BrokerageImportDataLoader {}
