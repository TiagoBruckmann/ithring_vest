---
applyTo: "test/**"
---

# Instruções de Testes — IthringVest (Flutter / Dart)

> Complementa o `.github/copilot-instructions.md` e o `.github/instructions/general.instructions.md`.
> As regras de negócio testadas aqui vêm do `docs/product-context.md`; se um teste exigir uma regra marcada como
> _(em aberto)_, **não invente o comportamento esperado**: pergunte.

---

## 1. Estado atual (leia primeiro)

- `flutter_test`, **`mocktail`** e **`bloc_test`** já estão nas `dev_dependencies`.
- `test/` já existe e espelha `lib/`. Reutilize os helpers:
    - `test/helpers/mocks.dart` — mocks de DataSources, Repos, UseCases e stores;
    - `test/helpers/fixtures/` — `buildAccount`, `buildUser` e as moedas `brl`, `usd`, `jpy`;
    - `test/helpers/secure_storage_mock.dart` — `mockSecureStorage()`, armazenamento em memória para código que usa `Session.localStorage`.
- Qualquer outro pacote de teste (ex.: `fake_cloud_firestore` para testar DataSources, `golden_toolkit`) exige aprovação do usuário.
- Flutter 3.47.5 / Dart 3.13.4.

---

## 2. Estrutura

`test/` espelha `lib/` arquivo por arquivo:

```
test/
├── core/
│   ├── data/
│   │   ├── datasource/     # account_data_source_test.dart (opcional; exige Firestore falso)
│   │   ├── model/          # account_model_test.dart
│   │   └── repositories/   # account_repo_test.dart
│   └── domain/
│       ├── entities/
│       └── usecases/       # account_use_case_test.dart
├── design_system/
│   ├── formatters/         # coin_formatter_test.dart
│   └── widgets/
├── modules/
│   └── auth/app/login/cubit/login_cubit_test.dart
└── helpers/                # mocks, fixtures e builders compartilhados
    ├── mocks.dart
    └── fixtures/
```

- Um arquivo `_test.dart` por arquivo de produção.
- Mocks reutilizáveis em `test/helpers/mocks.dart`; dados de exemplo em `test/helpers/fixtures/`.
- O estilo do time vale também nos testes (`if ( cond ) {`, imports `package:ithring_vest/...`, sem `dart format`).

---

## 3. O que mockar em cada camada

| Sob teste | Mocka | Verifica |
|---|---|---|
| `XRepoImpl` | `XDataSource` | conversão exception → `Failure` correta; `Right` no sucesso |
| `XUseCase` | `XRepo` | repasse de parâmetros; regras de negócio do use case |
| Cubit | UseCases | sequência de estados (`bloc_test`) |
| Store MobX | UseCases | valores de `@observable`/`@computed` após `@action` |
| Model | — | `fromJson`/`toJson` ida e volta; campos ausentes ou com tipo errado |
| Widget | Cubit/Store (ou estado fixo) | renderização de loading, sucesso, vazio e erro |

- **Nunca** acesse Firebase real, rede real ou `.env` em testes.
- Exceptions usadas nos mocks: as de `core/data/exceptions/exception.dart` (`ServerExceptions`, `UnauthorizedException`, ...).
- Failures esperadas: as de `core/domain/failures/failure.dart` (`ServerFailure`, `UnauthorizedFailure`, `GeneralFailure`, ...).
- Registre `registerFallbackValue` para tipos usados com `any()`.

### Acoplamentos que ainda existem

- Models e entities usam `Session.coinFormatter` (sem Firebase, funciona em teste). `Session.crash`, `Session.appEvents` e `Session.globalContext` **não** funcionam em teste: não chame código que dependa deles (ex.: `UserMobx.setUser`; use `runInAction(() => store.user = ...)`).
- Stores e cubits recebem dependências por construtor: monte-os com mocks (`AccountMobx( accountUseCase, ... )`).
- Ao importar `mobx` junto com `mocktail`, use `show runInAction` (os dois exportam `when`).
- Não refatore código de produção só para testar: **sinalize** o acoplamento e proponha a extração, pedindo confirmação antes.

---

## 4. Prioridades (regras financeiras primeiro)

Cubra nesta ordem. Cada item inclui os casos mínimos.

1. **Models e moeda** (`core/data/model`)
    - `fromJson` → `toJson` ida e volta preservando `coin_acronym`, `coin_symbol`, separadores e `decimal_places` (Account, Category, Card, User, Coin, TypeAccount).
    - `fromEntity` e `copyWith` **não perdem** `coinAcronym`, `decimalPlaces`, filhas nem agregadores.
    - Documento sem campo obrigatório (ex.: `coin_acronym`) lança `TypeError` — é o comportamento esperado (o app ainda não tem dados antigos).
    - `TypeAccountModel.decimalPlaces` (precisão de quantidade de cripto) não é usado para formatar dinheiro.
2. **`CoinFormatter`** (`design_system/formatters/coin_formatter.dart`)
    - `intToCoin`: zero, negativo, valores grandes (ex.: 999.999.999,99), separadores diferentes (`R$` / `$` / `€`).
    - `maskToInt` / `doubleToInt`: conversão exata com truncamento além da 2ª casa (`19.99` → `1999`, `0.1 + 0.2` → `30`, `1.005` → `100`). Se um resultado parecer errado, **reporte**; não altere o formatter dentro de uma tarefa de teste.
    - `maskToDouble` com string vazia ou inválida → `0.0`.
    - Ida e volta `intToCoin` → `maskToInt` para cada moeda padrão, **sempre passando os separadores dela**: BRL `R$ 1.000,50`, USD `$ 1,000.50`, JPY `¥ 1,000` (`decimal_places` = 0, sem separador decimal).
    - `decimal_places` só afeta exibição; o `int` persistido continua valor × 100.
3. **Hierarquia de contas**
    - Conta pai com N filhas; filha não pode ter filha; conta só tem um pai.
    - Agregador pai = saldo do pai + soma das filhas, calculado em tempo de execução.
    - Exclusão bloqueada para conta (independente, pai ou filha) com saldo ≠ 0.
4. **Conversão de moeda e cotação** (quando implementadas)
    - Conversão pela taxa, com arredondamento explícito; mesma moeda = sem conversão.
    - Falha da Brapi (timeout, 4xx, 5xx, resposta malformada) → `Failure` distinta, sem quebrar o patrimônio exibido.
    - Nunca usar o símbolo para identificar a moeda; usar `coin_acronym`.
    - Conversão entre moedas com `decimal_places` diferentes.
5. **Lançamentos de investimento** — atualização de quantidade e **preço médio** (compra inicial, compras sucessivas, quantidade fracionária).
6. **Saúde financeira** — limites das faixas Bom / No caminho / Ruim (0, valores de fronteira, 100) **somente** depois que a fórmula for definida; até lá, teste o comportamento atual e marque como provisório.
7. **Repos** — cada exception mapeada para a `Failure` certa.
8. **Cubits** — loading → sucesso / erro; botão de envio desabilitado durante loading (sem duplo envio).
9. **Widgets e goldens** das telas-chave (login, dashboard, carteira, lançamentos) em **light e dark** e com fonte ampliada.

---

## 5. Padrões

- **Arrange / Act / Assert**, um conceito por teste.
- Nomes descritivos em inglês: `'should return UnauthorizedFailure when data source throws UnauthorizedException'`.
- Agrupe com `group( 'AccountRepoImpl.getUserAccounts', () { ... } );`.
- **Determinismo:** nada de `DateTime.now()`, `Random` ou rede reais. Injete datas/relógio; use datas fixas em UTC nas fixtures.
- Dinheiro sempre em `int` (menor unidade da moeda) nas fixtures, com `coin_acronym` e `decimal_places` coerentes; nunca `double` para valor monetário.
- Teste **comportamento**, não implementação; evite `verify` de chamadas irrelevantes.
- Goldens só são atualizados com intenção explícita (`--update-goldens` a pedido do usuário).

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:ithring_vest/core/data/datasource/account_data_source.dart';
import 'package:ithring_vest/core/data/exceptions/exception.dart';
import 'package:ithring_vest/core/data/repositories/account_repo.dart';
import 'package:ithring_vest/core/domain/failures/failure.dart';
import 'package:mocktail/mocktail.dart';

class MockAccountDataSource extends Mock implements AccountDataSource {}

void main() {
  late MockAccountDataSource dataSource;
  late AccountRepoImpl repo;

  setUp( () {
    dataSource = MockAccountDataSource();
    repo = AccountRepoImpl( dataSource );
  } );

  group( 'AccountRepoImpl.getUserAccounts', () {
    test( 'should return UnauthorizedFailure when data source throws UnauthorizedException', () async {
      // Arrange
      when( () => dataSource.getUserAccounts( any() ) ).thenThrow( UnauthorizedException( 'unauthorized' ) );

      // Act
      final result = await repo.getUserAccounts( false );

      // Assert
      expect( result.isLeft(), isTrue );
      expect( result.getLeft().toNullable(), isA<UnauthorizedFailure>() );
    } );
  } );
}
```

> Confira a assinatura real dos construtores de exceptions e failures antes de copiar o exemplo.

---

## 6. Rodando e reportando

```bash
flutter test                       # tudo
flutter test test/core/            # uma pasta
flutter test --coverage            # cobertura (lcov em coverage/lcov.info)
```

- Meta: ≥ 80% em `core/domain` e `core/data`. **Não afirme números de cobertura que não mediu.**
- Ao terminar, reporte: testes criados, comando rodado e **saída real**, falhas encontradas no código de produção (sem corrigi-las silenciosamente) e casos que não puderam ser testados.