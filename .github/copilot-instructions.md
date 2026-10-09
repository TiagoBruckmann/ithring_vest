# Instruções do GitHub Copilot — IthiringVest

## 1. Sobre o projeto

**IthiringVest** é um aplicativo financeiro (Android / iOS) de **controle de patrimônio**.

Funcionalidades principais:

- **Carteira**: ativos, passivos, bens móveis, bens imóveis, carteira nacional e internacional, cotação de moedas internacionais.
- **Lançamentos**: receita, despesa, transferência e investimento.
- **Categorias de gasto**: essenciais e não essenciais.
- Outras funcionalidades de gestão patrimonial.

Por ser um app **financeiro**, segurança, precisão numérica e privacidade têm prioridade sobre conveniência.

**Stack:** Flutter 3.47.5 / Dart 3.13.4 · MobX + Cubit · Firebase (Firestore, Authentication, Performance, Crashlytics, Analytics, App Check) · OneSignal · GitHub Actions.

---

## 2. Comportamento esperado do Copilot

- Responda **sempre em português**.
- Explicações **curtas, focadas no código**. Explique o **porquê** apenas das decisões de arquitetura.
- **Avise explicitamente** quando uma solicitação do usuário violar alguma regra deste arquivo, e proponha a alternativa correta.
- **Siga estritamente os padrões já existentes** no projeto; consulte arquivos vizinhos antes de criar algo novo.
- **Nunca adicione dependências** ao `pubspec.yaml` sem perguntar antes.
- Ao criar uma feature, gere a **estrutura completa**: `data` + `domain` + `presentation` + testes.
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
- **Extension methods** são bem-vindos para utilitários (ex.: `int.toCurrency()`, `DateTime.toDisplayDate()`).
- Use `const` sempre que possível.
- Uma classe pública por arquivo.
- Incentive recursos do **Dart 3**: `sealed class`, `records`, pattern matching, `switch` expressions.
- Comentários e docs: apenas `///` em APIs públicas e em lógica complexa. Código deve ser autoexplicativo; não comente o óbvio.

### 3.3 Imports e lint

- **Sempre** `import 'package:ithiringvest/...';` — nunca imports relativos.
- Lint: `flutter_lints` + regras extras definidas em `analysis_options.yaml`. Não gere código que introduza warnings.

### 3.4 Idioma e nomenclatura

- **Código** (classes, variáveis, métodos, arquivos) em **inglês**.
- **Comentários** em **inglês**.
- **Textos de UI** em português via **`flutter_i18n`** — nunca hardcoded em widgets.
- **Commits** em inglês seguindo **Conventional Commits** (`FEAT:`, `FIX:`, `REFACTOR:`, `TEST:`, `CHORE:`, `DOCS:`).
- Arquivos em `snake_case` com sufixo do tipo: `asset_repository.dart`, `register_cubit.dart`, `session_store.dart`.
- Implementações usam sufixo `Impl` / `_impl`: `asset_repository_impl.dart`.

---

## 4. Arquitetura

### 4.1 Padrão: Clean Architecture (com UseCases), organização feature-first

```
├── assets/languages/   # arquivos do flutter_i18n
├── assets/img/      # imagens e ícones
lib/
├── core/
│   ├── data/
│   │    ├─ datasources/    # *_remote_datasource.dart (único lugar com Firebase)
│   │    ├── model/        # *_model.dart (DTOs)
│   │    ├── repositories/  # *_repository_impl.dart
│   │    ├── exceptions/    # exceptions
│   ├── domain/
│   │   ├── entities/       # *_entity.dart
│   │   ├── enums/          # enums
│   │   ├── failures/       # Falhas
│   │   ├── source/
│   │   │   ├── local/      # logs em realtime + flutter_secure_storage + env_settings
|   │   │   │  └── injection/  # get_it + injectable
|   │   │   │  └── mobx/    # Mobx global 
│   │   │   └── remote/     # App_events, crash, performance, etc.
│   │   └── usecases/       # um UseCase por ação
│   ├── routes/             # go_router + guards
│   ├── services/           # AnalyticsService, PushNotificationService, etc.
│   ├── utils/              # extensions e helpers
├── design_system/
|   ├── style/              # AppColors, AppSpacing, AppTextStyles, AppRadius
|   ├── formatters/         # Formatador para outras moedas 
│   └── widgets/            # widgets compartilhados
├── modules/
│   └── <feature>/
│       ├── routes/             # rotas da feature
│       ├── data/
│       │   ├── datasources/    # *_remote_datasource.dart (único lugar com Firebase)
│       │   ├── models/         # *_model.dart (DTOs)
│       │   └── repositories/   # *_repository_impl.dart
│       ├── domain/
│       │   ├── entities/       # *_entity.dart
│       │   ├── repositories/   # contratos abstratos
│       │   └── usecases/       # um UseCase por ação
│       └── app/
│           ├── cubit/          # Cubits e States (estado local)
│           ├── pages/
│           └── widgets/
├── session.dart      # Configurações e uso por sessão do usuário
└── main.dart
```

- **Single package**: todo o código em `lib/`. Não crie packages separados.
- Dependências fluem **sempre para dentro**: `presentation → domain ← data`.

### 4.2 Regras por camada

**domain**
- Não depende de `data` nem de `presentation`.
- **Pode** importar o SDK do Flutter quando necessário; **não** importa Firebase (`cloud_firestore`, `firebase_auth`, etc.).
- Contém `Entity`, contratos de `UseCase`.
- Retorna `Either<Failure, T>` (use o pacote `fpdart`).

**data**
- **Único** lugar onde Firebase e HTTP são acessados, via `RemoteDataSource`.
- `Model` estende/mapeia para `Entity`, com `fromMap` / `toMap` (ou o padrão já existente) e conversão para a entity.
- `RepoImpl` captura exceptions e converte em `Failure`.

**presentation**
- Widgets, Cubits e Mobx. Nunca acessam DataSource ou Firebase diretamente.
- Cubits/Mobx chamam **UseCases**, nunca Repositories diretamente.

### 4.3 Modelagem

- **Entity** (domain) e **Model** (data) são classes distintas, com mapeamento explícito entre elas.
- Imutabilidade e igualdade com **`equatable`**.
- Não use `freezed` nem `json_serializable` (não fazem parte da stack).

```dart
class AssetEntity extends Equatable {
  const AssetEntity( {
    required this.id,
    required this.name,
    required this.valueInMinorUnits,
    required this.currencyCode,
    required this.acquiredAt,
  } );

  final String id;
  final String name;
  final int valueInMinorUnits;
  final String currencyCode;
  final DateTime acquiredAt;

  @override
  List<Object?> get props => [id, name, valueInMinorUnits, currencyCode, acquiredAt];
}
```

### 4.4 Tratamento de erros

- `Either<Failure, T>` em UseCases e Repositories.
- `Failure` tipadas (ex.: `NetworkFailure`, `AuthFailure`, `ServerFailure`, `ValidationFailure`, `PermissionFailure`).
- DataSources lançam exceptions; `RepoImpl` converte em `Failure`.
- Nunca engula exceptions silenciosamente. Falhas inesperadas vão para o Crashlytics.

```dart
class GetAssetsUseCase {
  const GetAssetsUseCase( this._repository );

  final AssetRepository _repository;

  Future<Either<Failure, List<AssetEntity>>> call( GetAssetsParams params ) {
    return _repository.getAssets( params );
  }
}
```

---

## 5. Gerenciamento de estado

### 5.1 Divisão MobX × Cubit

| Escopo | Ferramenta | Exemplos |
|---|---|---|
| **Estado global** (compartilhado entre features/app inteiro) | **MobX** | sessão/usuário autenticado, preferências, moeda base, cotações em cache, estado de bloqueio do app |
| **Estado local** (tela/feature) | **Cubit** | formulário de cadastro, listagem de lançamentos, detalhe de ativo |

- Não crie um Cubit para algo que é realmente global, nem uma Store MobX para estado de uma única tela.
- Em caso de dúvida, **pergunte** ao usuário.

### 5.2 Cubit

- Estados seguem o padrão do projeto: **`abstract class` base estendendo `Equatable`**, com subclasses para cada estado.
- Nomenclatura: `<Feature>State`, `<Feature>Initial`, `<Feature>Loading`, `<Feature>Success`, `<Feature>Error`.

```dart
abstract class RegisterState extends Equatable {
  const RegisterState();

  @override
  List<Object?> get props => [];
}

class RegisterInitial extends RegisterState {
  const RegisterInitial();
}

class RegisterLoading extends RegisterState {
  const RegisterLoading();
}

class RegisterSuccess extends RegisterState {
  const RegisterSuccess();
}

class RegisterError extends RegisterState {
  const RegisterError( this.message );

  final String message;

  @override
  List<Object?> get props => [message];
}
```

- Emita estados somente se o Cubit não estiver fechado (`if ( isClosed ) { return; }`).
- **Em código novo, Cubits/Stores não devem receber `BuildContext`.** Navegação, SnackBars e diálogos são disparados na UI via `BlocListener` / `reaction`.
- Existem Cubits legados que importam `material.dart`. **Não refatore por conta própria**; em código novo, evite o import de `material.dart` no Cubit (use tipos de domínio e converta para cores/ícones na UI) e sinalize ao usuário quando encontrar o padrão legado.

### 5.3 MobX

- Use `mobx` + `mobx_codegen` com `build_runner` (`@observable`, `@action`, `@computed`).

```dart
part 'session_store.g.dart';

class SessionStore = _SessionStoreBase with _$SessionStore;

abstract class _SessionStoreBase with Store {
  @observable
  UserEntity? user;

  @computed
  bool get isAuthenticated => user != null;

  @action
  void setUser( UserEntity? value ) {
    user = value;
  }
}
```

### 5.4 Consumo na UI

- Cubit: `BlocBuilder`, `BlocListener`, `BlocConsumer`.
- MobX: `Observer` (`flutter_mobx`) com o escopo **mais estreito possível** para evitar rebuilds.
- Efeitos colaterais (navegação, snackbar) em `BlocListener` ou `reaction`, nunca dentro de `builder`.

---

## 6. Injeção de dependência, navegação e rede

- **DI:** `get_it` + `injectable` (`@injectable`, `@lazySingleton`, `@singleton`, `@module`). Registre contratos (`AssetRepository`), não implementações, via `@LazySingleton( as: AssetRepository )`.
- **Navegação:** `go_router`. Rotas centralizadas em `core/routes`. Use constantes para nomes/paths de rota.
- **Guarda de rotas:** `redirect` **centralizado** no `go_router`, baseado no estado de autenticação/bloqueio do `SessionStore`. Não verifique autenticação em cada tela.
- **HTTP externo** (cotações etc.): pacote `http`, encapsulado em um client em `core/network` consumido pelos DataSources. Defina timeout, trate status codes e converta erros em exceptions tipadas.
- **Cloud Functions:** operações críticas (cálculos, validações sensíveis) ficam no **backend**. Não duplique no client regras que precisam ser invioláveis.

---

## 7. Firebase e dados

### 7.1 Firestore

- Estrutura por **subcoleções do usuário**: `users/{uid}/assets/{id}`, `users/{uid}/entries/{id}`, etc.
- Acesso ao Firebase **somente** na camada `data` via `RemoteDataSource`.
- **Online-only**: não dependa de cache offline. Mantenha `persistenceEnabled: false` e trate indisponibilidade de rede com `Failure` e UI adequada (retry, mensagem clara).
- Use **`Future`** (`get()`) sempre. **Não** use `snapshots()` / `Stream` de Firestore.
- **Paginação** obrigatória em listas potencialmente grandes (lançamentos, histórico): `limit` + `startAfter`.
- Evite queries sem índice e leituras desnecessárias (custo e performance).

### 7.2 Valores monetários

- **Nunca use `double` para dinheiro.**
- Armazene valores como **`int` em unidades menores (centavos)** junto do **código da moeda** (ISO 4217): `valueInMinorUnits` + `currencyCode`.
- O app é **multi-moeda**: respeite o número de casas decimais de cada moeda (ex.: BRL/USD = 2, JPY = 0) ao converter e formatar.
- Cotações vindas de API podem ser decimais; faça a conversão para `int` com **arredondamento explícito e documentado**, em um único ponto (UseCase/util), nunca espalhado pela UI.
- Formatação centralizada via extension/formatter em `core/utils` — não formate dinheiro manualmente em widgets.

### 7.3 Datas e horas

- Persista datas como **string ISO 8601** (`toIso8601String()`).
- Em código novo, **sempre converta para UTC antes de persistir**: `DateTime.now().toUtc().toIso8601String()`.
- Ao ler, use `DateTime.parse( value )` e converta para local (`.toLocal()`) **somente na UI**.
- Ao tocar em código existente que use `DateTime.now().toIso8601String()` sem `toUtc()`, **sinalize** a inconsistência ao usuário.

### 7.4 Localização / i18n

- Textos de UI via **`flutter_i18n`** (chaves em arquivos de tradução; idioma padrão pt-BR). Nenhuma string de UI hardcoded.
- Adicione novas chaves nos arquivos de tradução sempre que criar texto visível.

---

## 8. UI e estilização

- **Material 3** (`useMaterial3: true`) com tema customizado.
- Temas **Light + Dark**. Toda tela deve funcionar nos dois.
- **Tokens centralizados** em `design_system/style`: `AppColors`, `AppSpacing`, `AppTextStyles`, `AppRadius`. Use-os em vez de valores soltos (`Color(0xFF...)`, `EdgeInsets.all(13)`).
- Cores semânticas (ganho/perda, essencial/não essencial) devem sair do tema, nunca ser definidas inline.
- **Fontes:** `google_fonts`. Configure as fontes no tema (`TextTheme`), não widget a widget.
- **Responsividade:** `LayoutBuilder` / `MediaQuery` com breakpoints próprios (definidos em um único lugar).
- **Assets:** caminhos de string manuais (`assets/...`); SVG com **`flutter_svg`** (`SvgPicture.asset`). Não é necessario declarar novos assets no `pubspec.yaml`.
- **Composição de widgets:**
  - Prefira classes `StatelessWidget` a métodos `_buildXxx()`.
  - Use `const` sempre que possível.
  - Widgets reutilizáveis ficam em `design_system/widgets` (globais) ou `features/<feature>/app/widgets` (da feature).
  - Gráficos (evolução patrimonial, distribuição de carteira) com **`fl_chart`**.
- **Acessibilidade (obrigatório):**
  - Use `Semantics` em elementos interativos e informativos (valores monetários, gráficos, ícones sem texto).
  - Respeite a escala de fonte do sistema (não fixe tamanhos que quebrem com `textScaler`).
  - Mantenha contraste mínimo adequado (WCAG AA).
  - Alvos de toque com pelo menos 48×48.

---

## 9. Segurança (obrigatório — app financeiro)

1. **Nunca logue dados sensíveis** (valores, CPF, e-mail, tokens), nem com `debugPrint`/`print`. **PII é proibido** em eventos do Analytics e no Crashlytics.
2. Tokens e segredos **somente** em `flutter_secure_storage`. Nunca em `SharedPreferences`.
3. **App Check** ativo (Play Integrity / App Attest). **Firestore Security Rules** validam `request.auth.uid` e os dados recebidos — o client nunca é confiável.
4. **Sem chaves/segredos hardcoded.** Use `--dart-define-from-file` (ou equivalente) e mantenha arquivos de segredos fora do repositório (`.gitignore`).
5. **Ofuscação em release:** `--obfuscate --split-debug-info=<dir>`, com upload dos símbolos ao Crashlytics.
6. **Toda entrada do usuário é validada** na UI **e** nas Security Rules.

### Autenticação e proteção do app

- Métodos: **e-mail/senha**, **Google Sign-In**, **Apple Sign-In** (exigido pela App Store por oferecer login social) e **biometria local** (`local_auth`).
- **Bloqueio do app** por biometria/PIN após tempo em background.
- **Ocultar o conteúdo no app switcher** (proteção contra captura/preview de tela) quando o app vai para background.
- **Detecção de root/jailbreak:** avisar ou bloquear conforme a política definida; não ignore o resultado da verificação.

---

## 10. Observabilidade e notificações

- **Analytics:** use o wrapper próprio `AppEvents` (em `core/domain/source/remote/`). **Não** chame `FirebaseAnalytics` diretamente fora dele. Nunca envie PII ou valores financeiros em parâmetros de evento.
- **Crashlytics:** use o wrapper próprio `Crash` (em `core/domain/source/remote/`). . **Não** chame `FirebaseCrashlytics` diretamente fora dele..
- **Performance:** crie **traces customizados** nos fluxos críticos (login, carga da carteira, sincronização de cotações).
- **OneSignal:**
  - Use o wrapper próprio `NotificationServices`; não chame o SDK diretamente nas features.
  - Vincule o usuário via `external_id` = **hash do uid**. **Nunca** e-mail/CPF.
  - Peça permissão de notificação em **momento contextual**, não no primeiro launch.
  - Trate **deep links** vindos de push via `go_router`.
  - **Nunca inclua valores financeiros** no corpo/título da notificação (aparecem na tela de bloqueio).

---

## 11. Testes

- Tipos: **unitários** (UseCases, Repositories, Cubits, Stores), **widget tests**, **golden tests** e **integration tests** (`integration_test`).
- **Mocks:** `mocktail`. **Cubits:** `bloc_test`.
- **Cobertura mínima: >= 80% em `domain` e `data`.**
- A estrutura de `test/` **espelha** `lib/`.
- Padrão **Arrange / Act / Assert** (ou Given / When / Then), com nomes de teste descritivos.
- Sempre sugira/crie testes ao gerar código novo, incluindo casos de falha (`Left( Failure )`).
- Goldens devem cobrir tema light e dark nas telas-chave.

```dart
blocTest<RegisterCubit, RegisterState>(
  'emits [Loading, Success] when register succeeds',
  build: () {
    when( () => registerUseCase( any() ) ).thenAnswer( ( _ ) async => const Right( null ) );
    return RegisterCubit( registerUseCase );
  },
  act: ( cubit ) => cubit.register( params ),
  expect: () => [const RegisterLoading(), const RegisterSuccess()],
);
```

---

## 12. Ambiente, CI/CD e dependências

- **Sem flavors**: um único ambiente / projeto Firebase. Nunca use dados reais de usuários para testes manuais ou automatizados sem cuidado; prefira o Firebase Emulator Suite em testes quando possível.
- **CI/CD:** GitHub Actions. Pipeline deve rodar: `flutter pub get`, `build_runner`, `flutter analyze`, `flutter test --coverage`.
- **Dependências:** versões com caret (`^`), revisão periódica. Pergunte antes de adicionar ou atualizar major versions.
- **Flutter:** instalação global (sem FVM). Respeite Flutter 3.47.5 / Dart 3.13.4; não use APIs deprecated.
- **Single package**; não crie estrutura multi-package.

---

## 13. Checklist antes de entregar código

- [ ] Camadas respeitadas (domain sem Firebase; Firebase só em DataSource).
- [ ] Estado global em MobX, local em Cubit; sem `BuildContext` em código novo de Cubit/Store.
- [ ] Dinheiro em `int` (unidade menor) + `currencyCode`; sem `double`.
- [ ] Datas em ISO 8601 UTC; conversão para local só na UI.
- [ ] Nenhum dado sensível em logs, Analytics, Crashlytics ou push.
- [ ] Textos via `flutter_i18n`; tokens do tema; `Semantics` aplicado.
- [ ] Estilo do time: `if ( cond ) {` com espaços e chaves sempre.
- [ ] Imports `package:`; sem editar arquivos gerados.
- [ ] Testes criados/atualizados e lembrete do `build_runner` quando aplicável.
- [ ] Nenhuma dependência nova sem confirmação.
