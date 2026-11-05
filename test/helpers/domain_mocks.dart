import 'package:ithring_vest/core/data/repositories/coin_repo.dart';
import 'package:ithring_vest/core/data/repositories/type_account_repo.dart';
import 'package:ithring_vest/core/domain/source/local/mobx/accounts/account_mobx.dart';
import 'package:ithring_vest/core/domain/usecases/card_use_case.dart';
import 'package:mocktail/mocktail.dart';

class MockCoinRepo extends Mock implements CoinRepo {}

class MockTypeAccountRepo extends Mock implements TypeAccountRepo {}

class MockCardUseCase extends Mock implements CardUseCase {}

class MockAccountMobx extends Mock implements AccountMobx {}
