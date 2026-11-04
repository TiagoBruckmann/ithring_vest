import 'package:ithring_vest/core/data/datasource/account_data_source.dart';
import 'package:ithring_vest/core/data/datasource/auth_data_source.dart';
import 'package:ithring_vest/core/data/datasource/card_data_source.dart';
import 'package:ithring_vest/core/data/datasource/category_data_source.dart';
import 'package:ithring_vest/core/data/repositories/account_repo.dart';
import 'package:ithring_vest/core/data/repositories/auth_repo.dart';
import 'package:ithring_vest/core/data/repositories/card_repo.dart';
import 'package:ithring_vest/core/data/repositories/category_repo.dart';
import 'package:ithring_vest/core/data/repositories/user_repo.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/card/card_mobx.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/user/user_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/auth_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/category_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/coin_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/type_account_use_case.dart';
import 'package:ithring_vest/core/domain/usecases/user_use_case.dart';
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
