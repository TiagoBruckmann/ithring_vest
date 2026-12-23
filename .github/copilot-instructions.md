# Instruções do GitHub Copilot — IthringVest

## 1. Sobre o projeto

**IthringVest** é um aplicativo financeiro (Android / iOS) de **saúde financeira e controle de patrimônio**.

Funcionalidades principais (detalhes e regras de negócio em `docs/product-context.md`, que **prevalece** em caso de conflito):

- **Contas**: hierarquia 1 pai → N filhas (sem neta), saldo próprio + agregador calculado em tempo de execução.
- **Carteira**: ativos (ações, FIIs, ETFs, renda fixa, cripto, internacionais), carteira nacional e internacional, multi-moeda com cotação via **AwesomeAPI**.
- **Lançamentos**: despesa, receita, transferência (inclusive entre moedas) e investimento.
- **Cartões de crédito** e **categorias de gasto** (essenciais e não essenciais, com limite mensal).
- **Saúde financeira**: pontuação 0–100 em 4 níveis (5 pilares, 14 indicadores; `docs/financial-health-engine.md`), calculada no app, com histórico mensal e objetivos financeiros.
- Passivos e bens móveis/imóveis ficam para a **V2** — não implemente sem pedido explícito.

Por ser um app **financeiro**, segurança, precisão numérica e privacidade têm prioridade sobre conveniência.

**Stack:** Flutter 3.50.4 / Dart 3.14.4 (DevTools 2.60.0) · MobX + Cubit · Firebase (Firestore, Authentication, Performance, Crashlytics, Analytics, App Check, Storage) · OneSignal · `fpdart` · `file_picker` + `pdfrx` (notas de corretagem, lidas só no aparelho) · GitHub Actions.
**Não há API própria nem Cloud Functions** (rotinas agendadas ficarão em Lambdas planejadas, fora deste repositório; veja `product-context.md` §9). Dados padrão e migrations vêm do repositório `ithring_vest_liquibase`.

---

## 2. Comportamento esperado do Copilot

- Responda **sempre em português**.
- Explicações **curtas, focadas no código**. Explique o **porquê** apenas das decisões de arquitetura.
- **Avise explicitamente** quando uma solicitação do usuário violar alguma regra deste arquivo, e proponha a alternativa correta.
- **Siga estritamente os padrões já existentes** no projeto; consulte arquivos vizinhos antes de criar algo novo.
- **Nunca adicione dependências** ao `pubspec.yaml` sem perguntar antes.
- Ao criar uma feature, gere a **estrutura completa**: DataSource + Model + Repo + UseCase (em `core/`) + Cubit/MobX + UI (em `modules/<feature>/app`) + testes.
- Consulte `docs/product-context.md` antes de implementar regra de negócio; itens _(em aberto)_ lá **não têm regra** — pergunte.
- **Sugira testes** sempre que criar ou alterar lógica.
- Quando gerar código anotado (MobX, injectable), **lembre o usuário de rodar**:
  `dart run build_runner build --delete-conflicting-outputs`
- Pode **sugerir refatorações** ao identificar code smells, mas **não refatore código fora do escopo** do pedido sem confirmação.
- Arquivos gerados (`*.g.dart`, `*.config.dart`, `*.freezed.dart`, etc.) **nunca** são editados manualmente nem sugeridos.

---

## 3. Estilo de código obrigatório do time

### 3.1 Espaçamento interno em parênteses

Todas as **estruturas de controle** (`if`, `for`, `while`, `switch`, `catch`) e **declarações de funções/métodos** usam **espaço dentro dos parênteses**. Chaves `{}` são **sempre obrigatórias**, mesmo para uma única linha.

```dart
// ✅ Correto
if ( isActive ) {
  return;
}

for ( final asset in assets ) {
  total += asset.valueInCents;
}

while ( hasNext ) {
  hasNext = await loadNext();
}

try {
  await repository.save(entry);
} catch ( e, stack ) {
  await crashlytics.recordError(e, stack);
}

Future<void> loadAssets( String userId ) async {
  // ...
}

// ❌ Incorreto
if (isActive) return;
for (final asset in assets) { ... }
Future<void> loadAssets(String userId) async { ... }
```

> Chamadas de função normais (ex.: `repository.save(entry)`) seguem o padrão já existente no código do projeto; aplique o espaçamento nas **declarações** e **estruturas de controle**.

> ⚠️ O `dart format` remove esses espaços. Não reformate arquivos inteiros automaticamente; preserve o estilo acima nas linhas que você editar.

### 3.2 Regras gerais

- `final` por padrão; `var` somente quando necessário.
- **Evite** `dynamic` e o operador `!` (null assertion). Use null-safety, `?.`, `??` e checagens explícitas.
- **Early return** em vez de `if/else` aninhado.
- **Named parameters** em construtores/métodos com **3 ou mais** parâmetros.
- **Extension methods** são bem-vindos para utilitários (ex.: `int.toCurrency()`, `DateTime.toDisplayDate()`).
- Use `const` sempre que possível.
- Uma classe pública por arquivo (exceção: contrato + `Impl` de repo e datasource ficam no mesmo arquivo, como no código atual).
- Incentive recursos do **Dart 3**: `sealed class`, `records`, pattern matching, `switch` expressions.
- Comentários e docs: apenas `///` em APIs públicas e em lógica complexa. Código deve ser autoexplicativo; não comente o óbvio.

### 3.3 Imports e lint

- **Sempre** `import 'package:ithring_vest/...';` — nunca imports relativos (o nome do package é `ithring_vest`).
- Material e Cupertino: importe `package:material_ui/material_ui.dart` e `package:cupertino_ui/cupertino_ui.dart`. `package:flutter/material.dart` e `package:flutter/cupertino.dart` estão obsoletos e derrubam a CI (`flutter analyze --fatal-infos`).
- Lint: `flutter_lints` + regras extras definidas em `analysis_options.yaml` (inclui `strict-casts`, `strict-inference`, `strict-raw-types`, `directives_ordering`, `unawaited_futures`, `use_build_context_synchronously`). Não gere código que introduza warnings.

### 3.4 Idioma e nomenclatura

- **Código** (classes, variáveis, métodos, arquivos) em **inglês**.
- **Comentários** em **inglês**.
- **Textos de UI** em português via **`flutter_i18n`** — nunca hardcoded em widgets.
- **Commits** em inglês seguindo **Conventional Commits** (`FEAT:`, `FIX:`, `REFACTOR:`, `TEST:`, `CHORE:`, `DOCS:`).
- Arquivos em `snake_case` com sufixo do tipo, seguindo o código atual:
  `account_data_source.dart`, `account_model.dart`, `account_repo.dart`, `account_use_case.dart`,
  `account_entity.dart`, `register_cubit.dart`, `register_state.dart`, `account_mobx.dart`.
- Implementações usam sufixo `Impl` na **classe**, no mesmo arquivo do contrato: `AccountRepo` / `AccountRepoImpl`, `AccountDataSource` / `AccountDataSourceImpl`.

---

## 4. Arquitetura

### 4.1 Padrão: Clean Architecture (com UseCases), camadas compartilhadas em `core/`

Esta é a estrutura **real** do projeto. Siga-a; não crie a estrutura "ideal" de outro projeto.

```
assets/
├── languages/              # pt.json e en.json (flutter_i18n)
└── img/                    # imagens e ícones
lib/
├── core/
│   ├── data/
│   │   ├── datasource/     # <entity>_data_source.dart — contrato + Impl (único lugar com Firebase de dados)
│   │   │   └── utils/      # firebase_utils.dart (validação de usuário etc.)
│   │   ├── model/          # <entity>_model.dart — estende a Entity; fromJson / toJson
│   │   ├── repositories/   # <entity>_repo.dart — contrato XRepo + XRepoImpl
│   │   └── exceptions/     # exception.dart
│   ├── domain/
│   │   ├── entities/       # <entity>_entity.dart
│   │   ├── enums/
│   │   ├── failures/       # failure.dart
│   │   ├── usecases/       # <entity>_use_case.dart — uma classe por entidade, um método por ação
│   │   └── source/         # infraestrutura (exceção à regra "domain não importa Firebase")
│   │       ├── local/      # app_logs, local_storage (flutter_secure_storage), env_settings
│   │       │   ├── injection/   # get_it + injectable (+ module/external_module.dart)
│   │       │   └── mobx/        # stores MobX globais: <entity>/<entity>_mobx.dart
│   │       └── remote/     # app_events, crash, performance
│   ├── routes/             # go_router + navigation; paths/ = constantes de rota de todos os módulos (<feature>_path.dart)
│   ├── services/           # firebase_options, language_service, notification_service
│   └── utils/              # validações e helpers
├── design_system/
│   ├── style/              # app_images.dart; theme/ (AppColorsLight, AppColorsDark, themes.dart)
│   ├── formatters/         # CoinFormatter, FieldsFormatter
│   └── widgets/            # widgets compartilhados; widgets/pages/ = formulários reutilizáveis (conta, cartão)
├── modules/
│   └── <feature>/          # hoje: auth, dashboard, wallet, categories, releases, analysis, financial_health, settings
│       ├── routes/         # <feature>_route.dart (os paths ficam em core/routes/paths)
│       └── app/            # pages; cubit/ (cubit + state); widgets/
├── session.dart            # singletons de sessão (usuário atual, formatters, serviços)
└── main.dart
```

- **Single package**: todo o código em `lib/`. Não crie packages separados.
- Hoje **toda** a camada de dados e domínio vive em `core/` e é compartilhada pelos módulos. Se uma feature nova tiver dados usados **só** por ela, **pergunte** antes de criar `data/`/`domain/` dentro do módulo.
- Fluxo: `app (Cubit/MobX) → UseCase → Repo → DataSource`.
- `modules/*` importa `core/` e `design_system/`. `core/` e `design_system/` **nunca** importam `modules/`. **Um módulo não importa outro.**
- Formulários usados em mais de um fluxo (ex.: criar/editar conta e cartão, no register **e** na carteira) ficam em `design_system/widgets/pages/`.

### 4.2 Regras por camada

**domain** (`core/domain`)
- Não depende de `data` nem de `app`.
- **Pode** importar o SDK do Flutter quando necessário; **não** importa Firebase (`cloud_firestore`, `firebase_auth` etc.), exceto em `core/domain/source/`.
- Contém Entities, enums, Failures e UseCases. UseCases retornam `Either<Failure, T>` (`fpdart`).
- Regras de negócio puras (agregador de conta pai, pontuação de saúde financeira, conversão de moeda, casas decimais, preço médio) ficam em UseCase ou classe de domínio **testável**, não em widget nem espalhadas pela UI.

**data** (`core/data`)
- **Único** lugar onde Firestore e HTTP de dados são acessados, via DataSource.
- Dependências externas (`FirebaseFirestore`, `FirebaseAuth`, `http.Client`) chegam **por construtor**, registradas no `ExternalModule`. Nunca `FirebaseFirestore.instance` ou `http.Client()` dentro do DataSource.
- `Model` estende a `Entity`, com `fromJson` / `toJson` (ou `fromEntity`). Campos obrigatórios com cast obrigatório (`as String`, `as int`); só campos realmente opcionais têm valor padrão. Números que podem vir como `int` ou `double` do Firestore são lidos como `num`.
- `RepoImpl` captura exceptions e converte em `Failure` com `ExceptionMapper.toFailure` (`core/data/exceptions/exception_mapper.dart`), que garante mensagens sempre como chave i18n.

**app** (`modules/<feature>/app`)
- Widgets, Cubits e uso das stores MobX. Nunca acessam DataSource, Repo ou Firebase diretamente.
- Cubits/MobX chamam **UseCases**.

### 4.3 Modelagem

- **Entity** (domain) e **Model** (data) são classes distintas; o Model estende a Entity e faz o mapeamento JSON.
- Imutabilidade e igualdade com **`equatable`**.
- Não use `freezed` nem `json_serializable` (não fazem parte da stack).
- Entities **não** carregam tipos de UI (`Icon`, `Color`, `Widget`). Ícones vindos do Firestore são `IconEntity` (código, fonte e cor como `int`), lidos por `IconModel.tryFromJson` e desenhados na UI pelo `AppIconWidget` (`design_system/widgets`).
- Regras puras de domínio já existentes: `AccountAggregator` (hierarquia, agregador, patrimônio por moeda, reserva de emergência) e `FinancialHealthCalculator` / `FinancialHealthMatrix` (pontuação). Reutilize-as.

```dart
class AssetEntity extends Equatable {
  const AssetEntity( {
    required this.id,
    required this.ticker,
    required this.quantity,
    required this.averagePriceInCents,
    required this.coinAcronym,
    required this.createdAt,
  } );

  final String id;
  final String ticker;
  final double quantity;            // quantity of shares/units, NOT money (fractional for crypto)
  final int averagePriceInCents;    // money: always int
  final String coinAcronym;         // ISO code, e.g. "BRL" — used to fetch quotes
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, ticker, quantity, averagePriceInCents, coinAcronym, createdAt];
}
```

> A forma de armazenar **quantidade** de ativos fracionários (cripto) não está formalizada; o padrão atual (`qtdStock`) usa `double`. Não altere sem perguntar.

### 4.4 Tratamento de erros

- `Either<Failure, T>` em UseCases e Repos.
- Use as `Failure` existentes em `core/domain/failures/failure.dart` (`ServerFailure`, `UnauthorizedFailure`, `InvalidResponseFailure`, `GeneralFailure`, `BusinessRuleFailure` para regras do produto e as de autenticação). Crie uma nova apenas se nenhuma servir, e avise.
- DataSources lançam as exceptions de `core/data/exceptions/exception.dart`; `RepoImpl` converte em `Failure`.
- Nunca engula exceptions silenciosamente. Falhas inesperadas vão para o Crashlytics via wrapper `Crash`.

```dart
@injectable
class AccountUseCase {
  final AccountRepo _repo;
  AccountUseCase( this._repo );

  Future<Either<Failure, List<AccountEntity>>> getUserAccounts( { bool isBlockedFilter = false } ) async {
    return _repo.getUserAccounts( isBlockedFilter );
  }
}
```

---
## 5. Gerenciamento de estado

### 5.1 Divisão MobX × Cubit

| Escopo | Ferramenta | Exemplos |
|---|---|---|
| **Estado global** (compartilhado entre features/app inteiro) | **MobX** | usuário autenticado (`UserMobx`), contas (`AccountMobx`), cartões, categorias, conexão, moeda padrão, cotações em cache |
| **Estado local** (tela/feature) | **Cubit** | formulário de login/cadastro, formulário de lançamento, detalhe de ativo |

- Não crie um Cubit para algo que é realmente global, nem uma Store MobX para estado de uma única tela.
- Em caso de dúvida, **pergunte** ao usuário.

### 5.2 Cubit

- Estados seguem o padrão do projeto: **`abstract class` base estendendo `Equatable`**, com subclasses para cada estado, no arquivo `<feature>_state.dart` (`part of '<feature>_cubit.dart'`).
- Nomenclatura (padrão de `login_state.dart`): `<Feature>State`, `<Feature>InitialState`, `<Feature>LoadingState`, `<Feature>SuccessState`, `<Feature>ErrorState`.
- `props` **completos** em todo estado com campos.

```dart
part of 'register_cubit.dart';

abstract class RegisterState extends Equatable {
  const RegisterState();

  @override
  List<Object?> get props => [];
}

class RegisterInitialState extends RegisterState {
  const RegisterInitialState();
}

class RegisterLoadingState extends RegisterState {
  const RegisterLoadingState();
}

class RegisterSuccessState extends RegisterState {
  const RegisterSuccessState();
}

class RegisterErrorState extends RegisterState {
  const RegisterErrorState( this.message );

  final String message;

  @override
  List<Object?> get props => [message];
}
```

- Emita estados somente se o Cubit não estiver fechado (`if ( isClosed ) { return; }`).
- **Cubits/Stores não recebem `BuildContext`, não usam `Session.globalContext`, não navegam e não mostram toasts.** Navegação, toasts e diálogos são disparados na UI via `BlocListener` / `BlocConsumer` / `reaction`.
  - Mensagem pontual de Cubit: emita um estado de mensagem (ex.: `RegisterMessageState`) seguido do estado da tela, e trate no `listener` (com `buildWhen` ignorando o estado de mensagem).
  - Navegação: emita um estado de destino (ex.: `LoginSuccessState`, `RegisterFinishedState`) e navegue no `listener`.
- Formulários criam a própria `GlobalKey<FormState>` (não existe `formKey` global) e validam na UI antes de chamar o Cubit/Store.

### 5.3 MobX

- Stores globais em `core/domain/source/local/mobx/<entity>/<entity>_mobx.dart`, com `mobx` + `mobx_codegen` + `build_runner` (`@observable`, `@action`, `@computed`).
- Padrão de declaração do projeto (veja `AccountMobx`):

```dart
part 'quote_mobx.g.dart';

@lazySingleton
class QuoteMobx extends _QuoteMobx with _$QuoteMobx {}

abstract class _QuoteMobx with Store {
  @observable
  DateTime? lastUpdatedAt;

  @computed
  bool get hasQuotes => lastUpdatedAt != null;

  @action
  void setLastUpdatedAt( DateTime value ) {
    lastUpdatedAt = value;
  }
}
```

- Stores **não** acessam DataSource/Repo diretamente: chamam UseCases, recebidos **por construtor** (`AccountMobx( super.accountUseCase, ... )`), nunca com `UseCase(getIt())`.
- O resultado de uma ação é exposto num `@observable StoreResult? result` (`StoreSuccess` / `StoreFailure`, em `mobx/store_result.dart`); falhas de carga de listas em `loadResult`. A UI usa o `StoreResultListener` (`design_system/widgets`) para mostrar o toast e navegar.
- Listas carregadas uma vez por sessão (`getAccounts({ forceRefresh })`); toda store global tem `reset()`, chamado no logout pelo `UserMobx.logout`.
- Valores **derivados** (agregador pai + filhas, total do patrimônio convertido, pontuação) devem ser `@computed` ou calculados em UseCase, **nunca persistidos** (exceção: o histórico mensal da avaliação em `financial_health`, só para comparação).

### 5.4 Consumo na UI

- Cubit: `BlocBuilder`, `BlocListener`, `BlocConsumer`.
- MobX: `Observer` (`flutter_mobx`) com o escopo **mais estreito possível** para evitar rebuilds.
- Efeitos colaterais (navegação, snackbar) em `BlocListener` ou `reaction`, nunca dentro de `builder`.

---

## 6. Injeção de dependência, navegação e rede

- **DI:** `get_it` + `injectable` (`@injectable`, `@lazySingleton`, `@singleton`, `@module`). Registre contratos, não implementações: `@Injectable( as: AccountRepo )`, `@Injectable( as: AccountDataSource )`.
- Dependências externas (`FirebaseFirestore`, `FirebaseAuth`, `http.Client`) ficam no `ExternalModule` (`core/domain/source/local/injection/module/external_module.dart`).
- **Navegação:** `go_router`. Paths (constantes) de todos os módulos em `core/routes/paths/<feature>_path.dart`, para que módulos e `design_system` naveguem sem importar outro módulo; as rotas (`GoRoute`) em `modules/<feature>/routes/<feature>_route.dart`. Use constantes para nomes/paths.
- **Guarda de rotas:** `redirect` centralizado em `RouterRegister` (sem usuário → apresentação; cadastro incompleto → cadastro). Não espalhe verificação de autenticação por tela.
- **HTTP externo (cotação AwesomeAPI):** pacote `http`, com o `http.Client` injetado no DataSource de cotação (não existe `core/network`; se uma camada de client compartilhado for necessária, **proponha antes**). Defina timeout, trate status codes e converta erros em exceptions tipadas.
  - A cotação é buscada pelo **código ISO** da moeda (`acronym`, ex.: `BRL`), nunca pelo símbolo de exibição.
  - URL e chave (opcional) da AwesomeAPI via `--dart-define` (`AWESOME_API_URL`, `AWESOME_API_KEY`) em `EnvSettings`; nunca hardcoded. O DataSource é o `QuoteDataSource` (`core/data/datasource/quote_data_source.dart`).
  - Cotações ficam só em memória no `QuoteMobx` (TTL de 1h, veja `product-context.md`); **não** busque cotação a cada abertura de tela. Telas leem `QuoteMobx.snapshot`; a busca acontece no `UserMobx.loadUserData`.
  - Toda conversão passa pelo `QuoteSnapshot.convert` / `QuoteConverter` (inteiro escalado, `BigInt`, half-even). Não converta na UI nem com `double`.
- **Sem API própria e sem Cloud Functions:** as regras das ações do usuário rodam no app (rotinas agendadas ficarão em Lambdas). Por isso regras críticas (saldo, transferência, exclusão de conta com saldo) precisam de validação no app **e** de regra correspondente no Firestore Security Rules sempre que possível.

---

## 7. Firebase e dados

### 7.1 Firestore

- Siga a estrutura **existente** de coleções (veja os DataSources antes de criar uma nova):
  - dados do usuário: `<coleção>/{uid}/{uid}/{docId}` (ex.: `accounts`, `cards`);
  - categorias por período: `categories/{date}/{uid}/{docId}`;
  - lançamentos por período: `releases/{yyyy-MM}/{uid}/{docId}` (mês local da data do lançamento);
  - faturas dos cartões: `invoices/{uid}/{uid}/{cardId}_{yyyy-MM}` (mês do vencimento; contrato com a Lambda em `product-context.md` §6.1);
  - perfil: `users/{uid}`;
  - notas de corretagem importadas: `brokerage_notes/{uid}/{uid}/{id}` (id determinístico, sem edição nem exclusão);
  - coleções padrão (somente leitura no app, mantidas pelo `ithring_vest_liquibase`): `coins`, `default_type_accounts`, `default_categories`, `payment_methods` (forma de pagamento das despesas).
- Nova coleção, campo ou mudança de forma de documento = **mudança de esquema**: pergunte antes e diga se exige migration no liquibase. O app **ainda não foi lançado** (não há dados reais), então hoje não é preciso compatibilidade retroativa; depois do lançamento, passa a ser obrigatória.
- **Security Rules não estão no repositório.** Quando uma mudança precisar de regra nova, atualize o `firestore.rules` (cópia local, ignorada pelo git) e mencione na resposta final o que mudou, para o usuário publicar no console.
- Acesso ao Firestore **somente** em `core/data/datasource`.
- **Online-only**: não dependa de cache offline; trate indisponibilidade de rede com `Failure` e UI adequada (retry, mensagem clara; veja `ConnectionMobx` e `verify_connection_widget`).
- Use **`Future`** (`get()`) sempre. **Não** use `snapshots()` / `Stream` de Firestore.
- **Paginação** obrigatória em listas potencialmente grandes (lançamentos, histórico): `limit` + `startAfter`.
- Operações compostas (criar conta + atualizar status do usuário, transferência, lançamento + saldo) com `WriteBatch` ou `Transaction`, como em `account_data_source.dart` (parâmetro `userStatus` gravado no mesmo batch).

### 7.2 Valores monetários

- **Nunca use `double` para dinheiro em código novo.**
- Toda conversão entre valor exibido e `int` persistido passa pelo **`CoinFormatter`** (`Session.coinFormatter`). Não crie conversões paralelas.
- Campos de moeda no Firestore (copiados da `CoinEntity` selecionada no momento da criação):

| Coleção | Código ISO | Símbolo | Separadores | Casas decimais |
|---|---|---|---|---|
| `coins` (padrão, liquibase) | `acronym` | `symbol` | `thousand_separator`, `decimal_separator` | `decimal_places` (ex.: BRL/USD = 2, JPY = 0) |
| `users`, `accounts`, `categories`, `cards` | `coin_acronym` | `coin_symbol` | idem | `decimal_places` |

- **Código ISO** (`acronym` / `coin_acronym`) é o que se usa para cotação e conversão; **símbolo** é só exibição e é ambíguo (`$` vale para USD, CAD, AUD…). Nunca deduza o código a partir do símbolo.
- Ao criar documento com valor, copie **código, símbolo, separadores e `decimal_places`** da moeda (padrão de `AccountEntity.createAccount`, `CardEntity.create`, `UserEntity` no register).
- Ao formatar um valor, passe **todos** os dados da moeda do próprio documento para `intToCoin` (`leftSymbol`, `thousandSeparator`, `decimalSeparator`, `decimalPlaces`), como em `wallet_page.dart` e `category_card_widget.dart`. Chamada sem esses parâmetros cai na moeda do usuário e exibe errado contas em outra moeda.
- **Comportamento do `CoinFormatter` (respeite; mudar é regra financeira — pergunte antes):**
  - O `int` persistido é sempre o valor × 100 (`_defaultMinorUnitDivisor`), para qualquer moeda. `decimal_places` controla **só a precisão de exibição** (com 0 casas, como JPY, não há separador decimal).
  - `maskToInt` / `maskToDouble` recebem os separadores da moeda do documento: **sempre** passe `thousandSeparator` e `decimalSeparator`. Sem eles, o parse assume BRL (`,` decimal). Entities já expõem getters prontos (`AccountEntity.amountInCents`, `CardEntity.valueLimitInCents` etc.).
  - A conversão texto/`double` → `int` usa aritmética inteira (`R$ 19,99` → `1999`, sem erro de ponto flutuante) e **trunca** o que passar da 2ª casa.
- **`decimal_places` em `default_type_accounts`** é a **precisão da quantidade** do ativo (BTC = 8, ETH = 18, USDC = 6), não da moeda. Não use para formatar dinheiro. Quantidades com 18 casas **não cabem em `int` de 64 bits** como unidades mínimas (máx. ≈ 9,2 ETH): não modele quantidade de cripto como `int` sem decisão explícita.
- Sem cotação para o par, **não some moedas diferentes** (agregador, patrimônio, saúde financeira): veja `docs/product-context.md`. Com cotação, o patrimônio é exibido na **moeda padrão do usuário** (`users.coin_acronym`), convertido pela cotação do momento.
- Cotações da AwesomeAPI são decimais: a conversão usa **arredondamento bancário (half-even)** no centavo, em **um único ponto** (`QuoteConverter`), nunca espalhado pela UI.
- Lançamento (despesa/receita) em categoria de outra moeda grava `category_amount` + `category_coin_*` (valor na moeda da categoria, pré-preenchido pela cotação do momento e editável; sem cotação, informado pelo usuário). O `value_spent` da categoria nunca recebe valor em outra moeda.
- Contas de cripto têm valor de mercado em tempo de execução (`AccountEntity.marketAmountInCents` / `valueInCents`, nunca persistido); agregadores usam `valueInCents`, a UI usa `displayAmount`.
- **Legado:** `AccountEntity.amount` e os valores de `CardEntity` ainda são `String` mascarada; use os getters em centavos e não propague o padrão.
- **`percentage` de cartão e categoria:** gravado de propósito (uso futuro), mas sempre **recalculado em toda gravação** pelo `usedPercentage` da entity; nunca regrave o valor lido do banco. A UI exibe o `usedPercentage`.

### 7.3 Datas e horas

- Persista datas como **string ISO 8601** (`toIso8601String()`).
- Em código novo, **sempre converta para UTC antes de persistir**: `DateTime.now().toUtc().toIso8601String()`.
- Ao ler, use `DateTime.parse( value )` e converta para local (`.toLocal()`) **somente na UI**.
- A chave mensal das categorias (`categories/{yyyy-MM}`) usa o mês **local** do usuário (mês de orçamento), não UTC.

### 7.4 Localização / i18n

- Textos de UI via **`flutter_i18n`**, com chaves em `assets/languages/pt.json` **e** `assets/languages/en.json` (idioma padrão pt-BR). Nenhuma string de UI hardcoded.
- Toda chave nova entra nos **dois** arquivos.

---

## 8. UI e estilização

- **Material 3** com tema customizado em `design_system/style/theme/themes.dart`.
- Temas **Light + Dark**. Toda tela deve funcionar nos dois (os mockups em `docs/mockups/` mostram só o dark).
- **Cores:** `AppColorsLight` / `AppColorsDark`, consumidas via `Theme.of( context )` / `ColorScheme`. Nada de `Color(0xFF...)` inline.
- **Espaçamento, raio e tipografia:** ainda **não há** tokens (`AppSpacing`, `AppRadius`, `AppTextStyles` não existem). Siga os valores já usados nos widgets vizinhos e, se um valor se repetir, **proponha** criar o token em `design_system/style/theme` antes de espalhar números mágicos.
- Cores semânticas (ganho/perda, essencial/não essencial, níveis Bom / No caminho / Ruim da saúde financeira) saem do tema, nunca inline. Cores sem lugar no `ColorScheme` ficam no `ThemeExtension` `AppSemanticColors` (`AppSemanticColors.of( context )`).
- **Fontes:** `google_fonts`, configuradas no tema (`TextTheme`), não widget a widget.
- **Imagens:** caminhos em `AppImages` (`design_system/style/app_images.dart`); SVG com **`flutter_svg`**. Não é necessário declarar novos assets no `pubspec.yaml` (as pastas já estão declaradas).
- **Composição de widgets:**
  - Prefira classes `StatelessWidget` a métodos `_buildXxx()`.
  - Use `const` sempre que possível.
  - Widgets reutilizáveis ficam em `design_system/widgets` (globais), formulários compartilhados em `design_system/widgets/pages`, e widgets de uma feature em `modules/<feature>/app/widgets`.
  - Gráficos (evolução patrimonial, distribuição de carteira) com **`fl_chart`**.
- **Mensagens de saúde financeira:** linguagem motivacional e construtiva, nunca julgadora ou constrangedora.
- **Acessibilidade (obrigatório):**
  - Use `Semantics` em elementos interativos e informativos (valores monetários, gráficos, ícones sem texto).
  - Respeite a escala de fonte do sistema (não fixe tamanhos que quebrem com `textScaler`).
  - Mantenha contraste mínimo adequado (WCAG AA).
  - Alvos de toque com pelo menos 48×48.

---

## 9. Segurança (obrigatório — app financeiro)

1. **Nunca logue dados sensíveis** (valores, CPF, e-mail, tokens), nem com `debugPrint`/`print`. Use `AppLogs` (`Session.logs`) sem PII. **PII é proibido** em eventos do Analytics e no Crashlytics.
2. Tokens e segredos **somente** em `flutter_secure_storage` (`LocalStorage`). Nunca em `SharedPreferences`.
3. **App Check** ativo (Play Integrity / App Attest). **Firestore Security Rules** (no console) validam `request.auth.uid` e os dados recebidos — o client nunca é confiável.
4. **Sem chaves/segredos hardcoded.** Use `--dart-define-from-file` (`EnvSettings`) e mantenha arquivos de segredos fora do repositório (`.gitignore`).
5. **Ofuscação em release:** `--obfuscate --split-debug-info=<dir>`, com upload dos símbolos ao Crashlytics.
6. **Toda entrada do usuário é validada** na UI **e** nas Security Rules.
7. **Bloquear/desbloquear cartão** é controle interno do app: não existe integração bancária. Nunca sugira integração, armazenamento de número completo do cartão, CVV ou credenciais bancárias.

### Autenticação e proteção do app

- **Implementado hoje:** e-mail/senha via `firebase_auth`, "esqueci minha senha" (`sendPasswordResetEmail`), logout (limpa todas as stores) e "lembrar de mim" — que guarda **só o e-mail**; a senha nunca é armazenada.
- **Planejado** (pacotes ainda **não** estão no `pubspec.yaml`; pergunte antes de adicionar): Google Sign-In, Apple Sign-In (exigido pela App Store se houver login social), biometria local (`local_auth`), bloqueio do app após tempo em background, ocultação de conteúdo no app switcher e detecção de root/jailbreak.

---

## 10. Observabilidade e notificações

- **Analytics:** use o wrapper `AppEvents` (`core/domain/source/remote/`, `Session.appEvents`). **Não** chame `FirebaseAnalytics` diretamente fora dele. Nunca envie PII ou valores financeiros em parâmetros de evento — o usuário é identificado só pelo uid; erros vão ao Analytics só como chave (`error_<chave>`), nunca com a mensagem bruta.
- **Crashlytics:** use o wrapper `Crash` (`core/domain/source/remote/`). **Não** chame `FirebaseCrashlytics` diretamente fora dele.
- **Performance:** use o wrapper `Performance` e crie **traces customizados** nos fluxos críticos (login, carga da carteira, busca de cotações).
- **OneSignal:**
  - Use o wrapper `NotificationServices`; não chame o SDK diretamente nas features.
  - Vincule o usuário via `external_id` = **hash do uid**. **Nunca** e-mail/CPF.
  - Peça permissão de notificação em **momento contextual**, não no primeiro launch.
  - Trate **deep links** vindos de push via `go_router`.
  - **Nunca inclua valores financeiros** no corpo/título da notificação (aparecem na tela de bloqueio).

---

## 11. Testes

Regras completas em `.github/instructions/testing.instructions.md`. Resumo:

> Os testes do motor de saúde financeira seguem também a seção 11 de `docs/financial-health-engine.md`.

- **Estado atual:** `mocktail`, `bloc_test`, `fake_cloud_firestore`, `firebase_auth_mocks`, `firebase_core_platform_interface` e `integration_test` (SDK) estão nas `dev_dependencies`; `test/` espelha `lib/`, com helpers em `test/helpers/`; os fluxos ponta a ponta ficam em `integration_test/`.
- **Os 4 tipos são obrigatórios** para o que for desenvolvido:
  - **unitários** — UseCases, Repos, DataSources (com `fake_cloud_firestore`/`firebase_auth_mocks`), Models, Entities, Cubits, Stores, formatters, utils e cálculos;
  - **widget tests** — toda page e widget (loading, sucesso, vazio e erro);
  - **golden tests** — telas e widgets visuais em **light e dark** (tag `golden`);
  - **integration tests** — fluxos completos do usuário em `integration_test/`, com UseCases mockados via `getIt` (sem Firebase real).
- **Mocks:** `mocktail`. **Cubits:** `bloc_test`. **Firestore/Auth:** `fake_cloud_firestore` / `firebase_auth_mocks`.
- **Prioridade:** regras financeiras do `product-context.md` (conversão de moeda, arredondamento, agregador de conta pai, exclusão bloqueada com saldo, preço médio, pontuação de saúde financeira, `CoinFormatter`).
- **Meta: 100% de cobertura de linhas em todo o `lib/`**, medida por `dart run tool/check_coverage.dart` (exclui só `*.g.dart`, `*.config.dart`, `firebase_options.dart` e `main.dart`). Código novo sem teste não está pronto.
- `test/` **espelha** `lib/`; padrão **Arrange / Act / Assert**, nomes descritivos; sempre incluir casos de falha (`Left( Failure )`).

```dart
blocTest<RegisterCubit, RegisterState>(
  'emits [Loading, Success] when register succeeds',
  build: () {
    when( () => authUseCase.register( any() ) ).thenAnswer( ( _ ) async => const Right( null ) );
    return RegisterCubit( authUseCase );
  },
  act: ( cubit ) => cubit.register( params ),
  expect: () => [const RegisterLoadingState(), const RegisterSuccessState()],
);
```

---

## 12. Ambiente, CI/CD e dependências

- **Sem flavors**: um único ambiente / projeto Firebase. Nunca use dados reais de usuários em testes; prefira o Firebase Emulator Suite quando possível.
- **Branches:** a branch padrão é a **`dev`**. Todo desenvolvimento é feito numa **branch nova criada a partir da `dev`** atualizada (`git checkout dev && git pull && git checkout -b <tipo>/<descricao>`), e o PR é aberto contra a `dev`. A `master` só recebe merge da `dev` (release). Nunca desenvolva direto na `dev` nem na `master`.
- **CI/CD:** GitHub Actions, em push e PR para `dev` e `master`. Pipeline deve rodar: `flutter pub get`, `flutter analyze`, `flutter test --coverage --exclude-tags golden` e `dart run tool/check_coverage.dart` (falha abaixo de 100%).
- **Dependências:** versões com caret (`^`), revisão periódica. Pergunte antes de adicionar ou atualizar major versions. `flutter_masked_text2` e os pacotes atuais continuam na stack.
- **Flutter:** instalação global (sem FVM). Respeite Flutter 3.50.4 / Dart 3.14.4; não use APIs deprecated.
- **Single package**; não crie estrutura multi-package.

---

## 13. Checklist antes de entregar código

- [ ] Camadas respeitadas (`app → usecase → repo → data_source`; Firebase só em DataSource; módulos não se importam).
- [ ] Regras do `docs/product-context.md` respeitadas (hierarquia 1 pai → N filhas, exclusão bloqueada com saldo, agregador e pontuação não persistidos, cotação por código ISO).
- [ ] Estado global em MobX, local em Cubit; sem `BuildContext`/`Session.globalContext` em código novo de Cubit/Store.
- [ ] Dinheiro em `int` (menor unidade, conforme `decimal_places`) + `coin_acronym`; sem `double` em código novo.
- [ ] Datas em ISO 8601 UTC; conversão para local só na UI.
- [ ] Nenhum dado sensível em logs, Analytics, Crashlytics ou push.
- [ ] Textos via `flutter_i18n` em `pt.json` e `en.json`; cores do tema; `Semantics` aplicado.
- [ ] Estilo do time: `if ( cond ) {` com espaços e chaves sempre.
- [ ] Imports `package:ithring_vest/`; sem editar arquivos gerados.
- [ ] Testes unitários, de widget, golden e de integração criados/atualizados; cobertura de 100% mantida (`tool/check_coverage.dart`); lembrete do `build_runner` quando aplicável.
- [ ] Trabalho feito numa branch nova a partir da `dev`, com PR para a `dev`.
- [ ] Regras de Firestore ou migrations do liquibase necessárias descritas ao usuário.
- [ ] Nenhuma dependência nova sem confirmação.