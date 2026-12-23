import 'package:ithring_vest/core/data/repositories/brokerage_note_repo.dart';
import 'package:ithring_vest/core/data/repositories/category_repo.dart';
import 'package:ithring_vest/core/data/repositories/monthly_summary_repo.dart';
import 'package:ithring_vest/core/data/repositories/quote_repo.dart';
import 'package:ithring_vest/core/domain/source/local/document_picker.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/connection/connection_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/analysis_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/auth_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/brokerage_note_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/financial_health_history_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/goal_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/invoice_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/payment_method_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/release_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/type_account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthUseCase extends Mock implements AuthUseCase {}

class MockAccountUseCase extends Mock implements AccountUseCase {}

class MockCardUseCase extends Mock implements CardUseCase {}

class MockCategoryUseCase extends Mock implements CategoryUseCase {}

class MockCoinUseCase extends Mock implements CoinUseCase {}

/// Only to build the real [CategoryUseCase] pure rules (it never reaches the repo).
class MockCategoryRepo extends Mock implements CategoryRepo {}

class MockTypeAccountUseCase extends Mock implements TypeAccountUseCase {}

class MockUserUseCase extends Mock implements UserUseCase {}

class MockReleaseUseCase extends Mock implements ReleaseUseCase {}

class MockInvoiceUseCase extends Mock implements InvoiceUseCase {}

class MockPaymentMethodUseCase extends Mock implements PaymentMethodUseCase {}

class MockAnalysisUseCase extends Mock implements AnalysisUseCase {}

class MockGoalUseCase extends Mock implements GoalUseCase {}

class MockFinancialHealthHistoryUseCase extends Mock implements FinancialHealthHistoryUseCase {}

class MockBrokerageNoteUseCase extends Mock implements BrokerageNoteUseCase {}

/// Only to build the real [BrokerageNoteUseCase] pure rules (they never reach the repos).
class MockBrokerageNoteRepo extends Mock implements BrokerageNoteRepo {}

class MockMonthlySummaryRepo extends Mock implements MonthlySummaryRepo {}

/// File picker of the system: the flows choose a fake PDF.
class MockDocumentPicker extends Mock implements DocumentPicker {}

/// [ConnectionMobx] that never subscribes to the connectivity_plus channels: the connection is
/// always valid, so the flows never depend on the device network.
class FakeConnectionMobx extends ConnectionMobx {

  @override
  void listenChangeConnectivityState() {}

  @override
  void cancelListen() {}

}

/// Quotations (AwesomeAPI): the real QuoteUseCase runs over this mocked repo.
class MockQuoteRepo extends Mock implements QuoteRepo {}
