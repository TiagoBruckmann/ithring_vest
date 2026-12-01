---
applyTo: "test/**"
---

# Instruções de Testes — IthringVest (Flutter / Dart)

> Complementa o `.github/copilot-instructions.md` e o `.github/instructions/general.instructions.md`.
> As regras de negócio testadas aqui vêm do `docs/product-context.md`; se um teste exigir uma regra marcada como
> _(em aberto)_, **não invente o comportamento esperado**: pergunte.

---

## 1. Estado atual (leia primeiro)

- `flutter_test`, **`mocktail`**, **`bloc_test`**, **`fake_cloud_firestore`**, **`firebase_auth_mocks`**, **`firebase_core_platform_interface`** e **`integration_test`** (SDK) já estão nas `dev_dependencies`.
- `test/` já existe e espelha `lib/`. Reutilize os helpers:
    - `test/helpers/mocks.dart` — mocks de DataSources, Repos, UseCases e stores;
    - `test/helpers/fixtures/` — `buildAccount`, `buildUser` e as moedas `brl`, `usd`, `jpy`;
    - `test/helpers/secure_storage_mock.dart` — `mockSecureStorage()`, armazenamento em memória para código que usa `Session.localStorage`;
    - `test/helpers/pump_app.dart` — `pumpApp( tester, widget, themeMode:, routes:, initialExtra:, textScale: )`, a casca do app para widget e golden tests;
    - `test/helpers/firebase_platform_mocks.dart` — `setupFirebasePlatformMocks( crashlyticsCollectionEnabled: )`: Firebase falso (core, Crashlytics,
      Analytics, Performance) para código que passa por `Session.crash`/`Session.appEvents`/`Session.performance`; registra os eventos enviados;
    - `test/helpers/plugin_channel_mocks.dart` — canais de OneSignal, device_info_plus, url_launcher e package_info;
    - `test/helpers/widget_test_helpers.dart` e `test/helpers/modules_test_helpers.dart` — `FakeConnectionMobx`, registro das stores no `getIt`,
      helpers de golden e de toasts;
    - `test/flutter_test_config.dart` — roda antes de cada arquivo e registra as fontes Roboto/Material Icons do SDK sob as famílias do tema
      (sem isso a fonte de teste Ahem quebra layouts e goldens). Os avisos `google_fonts was unable to load font` na saída são esperados.
      Estilos sem `fontFamily` (ex.: título do `AppBar`) continuam com a fonte padrão do teste (blocos) nos goldens; no aparelho usam a Roboto.
- Qualquer outro pacote de teste (ex.: `golden_toolkit`, `network_image_mock`) exige aprovação do usuário.
- **Meta: 100% de cobertura de linhas em todo o `lib/`**, com os **4 tipos de teste** obrigatórios: unitário, widget, golden e integração (seção 7).
- Flutter 3.47.5 / Dart 3.13.4.

---

## 2. Estrutura

`test/` espelha `lib/` arquivo por arquivo:

```
test/
├── core/
│   ├── data/
│   │   ├── datasource/     # account_data_source_test.dart (fake_cloud_firestore / firebase_auth_mocks)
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
    - Falha da AwesomeAPI (timeout, 4xx, 5xx, resposta malformada) → `Failure` distinta, sem quebrar o patrimônio exibido.
    - Nunca usar o símbolo para identificar a moeda; usar `coin_acronym`.
    - Conversão entre moedas com `decimal_places` diferentes.
5. **Lançamentos de investimento** — atualização de quantidade e **preço médio** (compra inicial, compras sucessivas, quantidade fracionária).
6. **Saúde financeira** — limites das faixas Bom / No caminho / Ruim (0, valores de fronteira, 100) **somente** depois que a fórmula for definida; até lá, teste o comportamento atual e marque como provisório.
7. **Repos** — cada exception mapeada para a `Failure` certa.
8. **Cubits** — loading → sucesso / erro; botão de envio desabilitado durante loading (sem duplo envio).
9. **DataSources** — com `FakeFirebaseFirestore` e `MockFirebaseAuth`: caminhos das coleções, `WriteBatch`, filtros e exceptions lançadas.
10. **Widgets e goldens** de **todas** as pages e widgets em **light e dark** (e com fonte ampliada nas telas-chave).
11. **Integration tests** dos fluxos completos (seção 7.3).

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
flutter test                                   # unitários + widget + golden
flutter test test/core/                        # uma pasta
flutter test --coverage --exclude-tags golden  # cobertura, igual à CI (lcov em coverage/lcov.info)
dart run tool/check_coverage.dart              # verifica 100% em lib/ e lista linhas/arquivos sem cobertura
flutter test --tags golden                     # só goldens
flutter test integration_test                  # integration tests (emulador/dispositivo)
```

- **Meta: 100% de cobertura de linhas em todo o `lib/`.** Ficam fora apenas `*.g.dart`, `*.config.dart`,
  `lib/core/services/firebase_options.dart` e `lib/main.dart` (bootstrap). O `tool/check_coverage.dart` conta como 0%
  qualquer arquivo de `lib/` que nenhum teste carregue — não basta cobrir só os arquivos importados.
- A cobertura é medida **sem** os goldens (`--exclude-tags golden`): toda linha de UI precisa ser coberta por widget test comum.
- Linha realmente inalcançável em teste (ex.: chamada direta a SDK de plataforma) não é motivo para baixar a meta:
  **sinalize** e proponha a extração para um wrapper injetável, pedindo confirmação antes de mudar `lib/`.
- **Não afirme números de cobertura que não mediu.**
- Ao terminar, reporte: testes criados, comando rodado e **saída real**, falhas encontradas no código de produção (sem corrigi-las silenciosamente) e casos que não puderam ser testados.

---

## 7. Widget, golden e integration tests

### 7.1 Widget tests

- Toda page e todo widget de `design_system/widgets` e `modules/*/app` tem um `<arquivo>_test.dart` espelhado em `test/`.
- Monte a árvore com o helper `pumpApp` de `test/helpers/` (tema light/dark, `FlutterI18n` com `assets/languages`, `go_router`/`Session`
  quando necessário). Stores e cubits vêm do `getIt` registrados com mocks (`getIt.registerSingleton<X>( mock )` no `setUp`, `getIt.reset()` no `tearDown`).
- Cubra **loading, sucesso, vazio e erro**, interações (tap, digitação, validação de formulário) e efeitos (navegação, toast, diálogo).
- Use `find.bySemanticsLabel` / `find.byType` / `find.byKey`; não dependa de texto traduzido quando houver alternativa estável.
- Fontes: o `google_fonts` não pode buscar fonte na rede em teste (`GoogleFonts.config.allowRuntimeFetching = false` no helper).

### 7.2 Golden tests

- Arquivos separados `<arquivo>_golden_test.dart`, com `@Tags( ['golden'] )` no topo (a tag é declarada em `dart_test.yaml`).
- Cada golden é gerado em **light e dark** (`goldens/<nome>_light.png` e `goldens/<nome>_dark.png`, ao lado do teste).
- As imagens são geradas no **Windows** (máquina do dono do projeto) e versionadas. A CI roda com `--exclude-tags golden`,
  porque a renderização muda entre sistemas operacionais.
- Criar golden novo: `flutter test --update-goldens --tags golden <arquivo>`. **Atualizar** golden existente só com intenção explícita.
- Use tamanho de tela fixo (`tester.view.physicalSize` + `devicePixelRatio`) e restaure no `addTearDown`.

### 7.3 Integration tests

- Ficam em `integration_test/` (fora de `test/`), um arquivo por fluxo: `login_flow_test.dart`, `register_flow_test.dart`,
  `dashboard_flow_test.dart`, `wallet_flow_test.dart`.
- Usam `IntegrationTestWidgetsFlutterBinding.ensureInitialized()` e o app real (rotas, tema, i18n), com os **UseCases mockados
  via `getIt`**. **Nunca** usam Firebase real, rede real nem `.env`.
- Cobrem o caminho feliz e pelo menos uma falha de cada fluxo (ex.: login com senha errada, carga de contas com erro).
- Toque sempre com o `tapVisible` do `integration_test/helpers/app_harness.dart`: no aparelho real o `enterText` abre o
  teclado virtual, que encolhe a tela depois que o offset do toque foi calculado; o helper fecha o teclado e espera o layout.
- Rodam em emulador/dispositivo (`flutter test integration_test -d <id>`); não contam para a cobertura de `lib/`.
- Sem dispositivo, dá para validá-los no host copiando a pasta para fora de `test/` (o `test/flutter_test_config.dart` inicializaria
  outro binding): `cp -r integration_test zz_integration_tmp && flutter test zz_integration_tmp; rm -rf zz_integration_tmp`.
