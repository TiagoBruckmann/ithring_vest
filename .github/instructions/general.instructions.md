---
applyTo: "**/*"
---

# Instruções Gerais — IthringVest (Flutter / Dart)

> Ele **complementa** o `.github/copilot-instructions.md` (arquitetura, stack e regras do projeto) e o `docs/product-context.md` (regras de negócio).
> Em caso de conflito, **o `product-context.md`, o `copilot-instructions.md` e as regras do time prevalecem** sobre qualquer recomendação genérica deste arquivo.
> Regras de testes estão em `.github/instructions/testing.instructions.md`.

Referências base: *Effective Dart*, *Flutter Architecture Guidelines* e *Flutter Performance Best Practices* (documentação oficial do time Flutter/Google).

---

## 1. Princípios gerais

1. **Legibilidade > esperteza.** Código é lido muito mais vezes do que escrito.
2. **Simples primeiro (KISS / YAGNI).** Não crie abstrações, parâmetros ou camadas "para o futuro".
3. **Responsabilidade única.** Cada classe, widget e função faz uma coisa.
4. **Fonte única da verdade.** Cada dado tem um dono (Repository/Store); a UI apenas reflete o estado.
5. **Fluxo de dados unidirecional.** Eventos sobem (UI → Cubit/Store → UseCase), estado desce (Cubit/Store → UI).
6. **Falhe de forma explícita e segura.** Em app financeiro, na dúvida, bloqueie a operação e informe o usuário em vez de assumir.
7. **Mudanças pequenas e focadas.** Não misture refatoração com nova funcionalidade no mesmo pedido.
8. **Siga o código existente.** Antes de criar algo novo, procure um exemplo similar no projeto e imite o padrão.

---

## 2. Dart — Effective Dart aplicado

### 2.1 Nomenclatura

| Elemento | Convenção | Exemplo |
|---|---|---|
| Classes, enums, typedefs, extensions | `UpperCamelCase` | `AssetRepository`, `EntryType` |
| Variáveis, métodos, parâmetros, named params | `lowerCamelCase` | `totalInCents`, `loadAssets` |
| Constantes | `lowerCamelCase` (não `SCREAMING_CASE`) | `defaultTimeout` |
| Arquivos, pastas, packages | `snake_case` | `account_repo.dart` |
| Membros privados | prefixo `_` | `_repository` |
| Booleanos | prefixo semântico | `isActive`, `hasError`, `canSubmit` |
| Siglas com 3+ letras | tratadas como palavra | `HttpClient`, `Cpf`, `Uuid` |

- Evite prefixos/sufixos redundantes (`AssetClass`, `kAsset`, `IAssetRepository`).
- Nomes devem **revelar intenção**. Evite `data`, `info`, `manager`, `helper`, `temp`, `x`.
- Funções com verbo (`fetchAssets`, `calculateTotal`); classes com substantivo.

### 2.2 Uso da linguagem

- Prefira `final`; use `const` em construtores e valores constantes.
- **Null safety:** evite `!`. Prefira `?.`, `??`, `??=`, pattern matching ou checagem com early return.
- **Não use `dynamic`.** Se for realmente necessário (ex.: parse de JSON), converta imediatamente para um tipo forte.
- Prefira **coleções literais** (`[]`, `{}`) e **spread/collection `if`/`for`** a mutações encadeadas.
- Use **`whereType<T>()`** em vez de `.where( ( e ) => e is T ).cast<T>()`.
- Use **cascade (`..`)** apenas quando melhora a leitura; não encadeie muitos.
- Use **interpolação** (`'Total: $total'`) em vez de concatenação com `+`.
- Prefira `isEmpty` / `isNotEmpty` a `length == 0` / `length > 0`.
- Use **`extension types`**, **`sealed class`**, **records** e **pattern matching** (Dart 3) quando simplificarem o código.
- Sempre use `trim()` em Strings.
- Use `switch` **expressions** exaustivos com `sealed class`/`enum` em vez de cadeias de `if/else`.
- Não use `late` para mascarar inicialização incorreta; prefira construtor, `final` ou nullable explícito.
- Enums com campos/métodos (enhanced enums) em vez de `switch` espalhado.

```dart
// ✅ Early return, sem `!`, tipos fortes
String describeEntry( EntryEntity? entry ) {
  if ( entry == null ) {
    return '';
  }

  return switch ( entry.type ) {
    EntryType.income => 'income',
    EntryType.expense => 'expense',
    EntryType.transfer => 'transfer',
    EntryType.investment => 'investment',
  };
}
```

### 2.3 Estilo do time (reforço — veja `copilot-instructions.md`)

- Espaço **dentro dos parênteses** em estruturas de controle e declarações de função: `if ( isActive ) {`, `for ( final x in list ) {`, `void load( String id ) {`.
- **Chaves sempre**, mesmo em corpo de uma linha.
- Early return em vez de `if/else` aninhado.
- Named parameters para 3+ parâmetros.
- Não rode `dart format` em arquivos inteiros (ele remove os espaços do estilo do time); preserve o estilo nas linhas editadas.

### 2.4 Documentação

- `///` apenas em APIs públicas e lógica não óbvia. Explique o **porquê**, não o **o quê**.
- Primeira linha: frase curta e completa terminada em ponto.
- Use `// TODO( nome ): descrição` com responsável; não deixe `TODO` sem contexto.
- **Nunca** deixe código comentado no repositório; use o Git.

---

## 3. Async, Futures e Streams

- Sempre **`await`** em Futures ou, se intencional, marque com `unawaited( ... )` (`dart:async`) e trate erros.
- Prefira `async/await` a `.then()` encadeado.
- Trate erros com `try/catch` **na fronteira correta** (RepositoryImpl converte em `Failure`; UI nunca captura exceptions cruas de Firebase).
- Não capture `catch ( e )` genérico para esconder erro; capture tipos específicos (`on FirebaseException catch ( e )`) quando possível e **sempre** preserve o `StackTrace`.
- **Após um `await` na UI**, verifique `if ( !context.mounted ) { return; }` antes de usar `BuildContext`.
- Em Cubits, verifique `if ( isClosed ) { return; }` antes de `emit` após operações assíncronas.
- **Cancele** `StreamSubscription`, `Timer`, `AnimationController`, `TextEditingController`, `FocusNode`, `ScrollController` e `reaction`/`autorun` do MobX no `dispose()`/`close()`.
- Operações **independentes** rodam em paralelo com `Future.wait`; **dependentes** rodam em sequência.
- Trabalho pesado de CPU (parse grande, cálculo de carteira extensa, agregações) vai para **`Isolate.run`** / `compute`, nunca na thread de UI.
- Evite **debounce ausente** em buscas/inputs que disparam requisições.

---

## 4. Widgets e UI

### 4.1 Construção

- Todo widget novo recebe `super.key` e usa **`const`** sempre que possível.
- Prefira **`StatelessWidget`**. Use `StatefulWidget` apenas para estado efêmero de UI (animações, controllers, foco).
- **Não crie métodos `_buildXxx()`** retornando widgets; extraia para uma classe `StatelessWidget`.
- Passe para o widget **apenas os dados de que ele precisa** (não o Cubit/Store inteiro, nem objetos grandes).
- Não faça lógica de negócio, parse, formatação pesada ou acesso a dados dentro do `build`.
- `build` deve ser **puro e rápido**: sem criar controllers, Futures, Streams ou instâncias caras dentro dele.

### 4.2 Tema e design

- Use `Theme.of( context )` / `ColorScheme` / `TextTheme` e as cores do projeto (`AppColorsLight` / `AppColorsDark`). Tokens de espaçamento, raio e tipografia ainda não existem: proponha criá-los antes de repetir valores.
- **Não** use cores, tamanhos ou estilos "mágicos" inline.
- Prefira componentes Material 3 (`FilledButton`, `NavigationBar`, `SegmentedButton`, etc.).
- Use `Theme`-aware colors para suportar **light e dark**.
- Prefira APIs **não deprecated** (ex.: `Color.withValues( alpha: ... )` em vez de `withOpacity`, `WidgetStateProperty` em vez de `MaterialStateProperty`, `PopScope` em vez de `WillPopScope`, `TextScaler` em vez de `textScaleFactor`). Rode `flutter analyze` e `dart fix --apply` para detectar outras.

### 4.3 Layout

- Evite tamanhos fixos que quebrem em telas pequenas ou com fonte ampliada; use `Flexible`, `Expanded`, `Wrap`, `FittedBox`, `ConstrainedBox`.
- Evite overflow: textos longos com `maxLines` + `overflow`, ou layouts que cresçam.
- Respeite `SafeArea`, teclado (`MediaQuery.viewInsetsOf`) e orientação.
- Prefira `MediaQuery.sizeOf( context )` / `MediaQuery.textScalerOf( context )` a `MediaQuery.of( context )` para reduzir rebuilds desnecessários.
- Use `SizedBox` para espaçamento (com tokens de `AppSpacing`), não `Container` vazio.
- Use `Gap`/`SizedBox` consistente; não use `Padding` aninhado desnecessariamente.

### 4.4 Listas e rolagem

- Listas dinâmicas **sempre** com `ListView.builder` / `ListView.separated` / `SliverList.builder`. Nunca `ListView( children: [...] )` para listas grandes.
- Defina `itemExtent`/`prototypeItem` quando os itens tiverem altura uniforme.
- Use `Key` estável (`ValueKey( item.id )`) em itens reordenáveis/removíveis.
- Combine rolagem com `CustomScrollView` + slivers em vez de `ListView` dentro de `SingleChildScrollView`.
- Implemente **paginação** (scroll infinito) onde a fonte de dados for paginada.

### 4.5 Imagens, SVG e assets

- Dimensione imagens (`cacheWidth` / `cacheHeight`) para evitar decodificar em resolução maior que a exibida.
- SVG via `flutter_svg` (`SvgPicture.asset`). Evite SVGs muito complexos.
- Sempre forneça `errorBuilder`/`placeholder` em imagens de rede.
- Os assets já estão declarados no `pubspec.yaml` através da pasta `assets/{nome_da_pasta}` portanto, não é necessário declará-los novamente.

### 4.6 Formulários e entrada

- Use `Form` + `GlobalKey<FormState>` ou o padrão existente; validação clara e mensagens via `flutter_i18n`.
- Configure `keyboardType`, `textInputAction`, `autofillHints` e `inputFormatters` corretos (ex.: máscara de valores monetários).
- Desabilite o botão de envio durante `Loading` para evitar **duplo envio** (crítico em lançamentos financeiros).
- Campos sensíveis: `obscureText`, `enableSuggestions: false`, `autocorrect: false`.

### 4.7 Acessibilidade

- `Semantics` / `semanticsLabel` em ícones, gráficos e valores monetários (leitura clara: "mil e quinhentos reais").
- Alvos de toque ≥ 48×48 dp.
- Contraste mínimo WCAG AA, em light e dark.
- Não transmita informação **apenas por cor** (ganho/perda também com ícone/sinal/texto).
- Suporte a escala de fonte do sistema sem quebrar layout.

---

## 5. Performance

1. **Meça antes de otimizar** (Flutter DevTools, modo `--profile`, Firebase Performance). Nunca meça em debug.
2. Minimize rebuilds: `const`, widgets pequenos, `BlocSelector`, `Observer` com escopo estreito, `buildWhen`/`listenWhen` quando útil.
3. Evite `setState` no topo de árvores grandes.
4. Evite operações custosas no `build`: `saveLayer` (`Opacity`, `ClipRRect` com `antiAlias` pesado, `ShaderMask`), sombras em listas grandes, `BackdropFilter`.
   - Prefira `AnimatedOpacity`/`FadeTransition` a `Opacity` animado.
5. Use `RepaintBoundary` em áreas que animam/repintam isoladamente (ex.: gráficos).
6. Animações com `AnimatedBuilder` + `child` pré-construído, não reconstruindo a subárvore inteira.
7. Use `const` em `TextStyle`, `EdgeInsets`, `BorderRadius` e afins quando possível.
8. Evite `Opacity`/`Visibility` para "esconder" widgets caros; remova-os da árvore.
9. Gráficos (`fl_chart`): limite o número de pontos plotados (agregue/amostre séries longas) e evite recalcular dados a cada frame.
10. **Startup:** inicialize no `main()` somente o essencial (Firebase, DI, crash handlers); adie o restante (OneSignal, prefetch) para depois do primeiro frame.
11. Acompanhe o tamanho do app; remova dependências e assets não usados.

---

## 6. Gerenciamento de estado e ciclo de vida (resumo)

- **Estado global → MobX; estado local → Cubit** (detalhes no `copilot-instructions.md`).
- Estados do Cubit são **imutáveis** (`Equatable`); nunca mute listas/objetos do estado atual — crie novas instâncias.
- Cubit/Store **não** conhece `BuildContext` (em código novo) nem widgets.
- Cubits de tela são fornecidos com `BlocProvider` no escopo mais baixo possível e **fechados automaticamente** pelo `BlocProvider`. Se criar manualmente, chame `close()`.
- Nunca guarde estado de negócio em `StatefulWidget`.
- Evite `GetIt` dentro de widgets para "puxar" lógica de negócio; injete via construtor/`BlocProvider`.
- Tratar sempre os 4 estados de uma tela: **loading, sucesso, vazio e erro** (com ação de retry).

---

## 7. Camada de dados e Firebase

- Firebase **somente** nos DataSources de `core/data/datasource`.
- Leia o **mínimo necessário**: use `where`, `limit`, `select`/campos específicos quando aplicável; evite carregar coleções inteiras.
- **Paginação** com `limit` + `startAfter` em listas grandes.
- **Operações financeiras compostas** (ex.: transferência entre contas, ajuste de saldo + criação de lançamento) devem ser **atômicas**: use `Transaction` ou `WriteBatch` — nunca duas escritas independentes.
- **Não há back-end nem Cloud Functions**: regras críticas rodam no app. Valide no UseCase **e** descreva ao usuário a regra correspondente para o Firestore Security Rules (que fica só no console).
- Coleções padrão (`coins`, `default_type_accounts`, `default_categories`, `payment_methods`) são **somente leitura** no app; mudanças nelas vão por migration no `ithring_vest_liquibase`.
- **Idempotência:** operações que possam ser repetidas (retry, duplo toque) não podem duplicar lançamentos (use IDs gerados no client/ idempotency key).
- Converta `FirebaseException` / `FirebaseAuthException` em exceptions/`Failure` do domínio; **não vaze tipos do Firebase** para domain ou presentation.
- Mapeie códigos de erro para mensagens amigáveis (via `flutter_i18n`), sem expor detalhes técnicos ao usuário.
- Planeje **índices compostos** necessários e documente-os no PR.
- Nos Models, leia campos obrigatórios com cast obrigatório (`as String`, `as int`) — um documento incompleto é erro e deve falhar, não virar valor padrão silencioso (ex.: moeda caindo em BRL). Só campos realmente opcionais têm valor padrão; números que o Firestore pode devolver como `int` ou `double` são lidos como `num`.
- O app **ainda não foi lançado** (não há dados reais), então hoje não é preciso compatibilidade retroativa. Depois do lançamento, ao evoluir o esquema, mantenha compatibilidade com as versões antigas do app (migration no liquibase ou leitura com valor padrão).

---

## 8. Rede (HTTP externo)

- Todas as chamadas passam pelo pacote `http`.
- Configure **timeout**, headers padrão e tratamento de status code.
- Trate **sem conexão**, **timeout**, **4xx**, **5xx** e **resposta malformada** como `Failure` distintas.
- Nunca confie no formato da resposta: valide/parseie defensivamente.
- Use **HTTPS** sempre. Considere *certificate pinning* para APIs financeiras sensíveis.
- Cotações (Brapi): buscadas pelo **código ISO** da moeda (`coin_acronym`), nunca pelo símbolo. **Não** busque a cada abertura de tela (problema da versão antiga). A estratégia de cache/atualização está _(em aberto)_: proponha (ex.: cache em memória no MobX com TTL e data/hora da última atualização visível) e **pergunte** antes de implementar.
- Retry apenas em operações **idempotentes**, com backoff.
- Não logue request/response com dados sensíveis.

---

## 9. Tratamento de erros e logging

- Não use `print`. Use o serviço de log do projeto `AppLogs` **sem dados sensíveis**.
- Erros inesperados → **Crashlytics** (com `StackTrace`), sem PII.
- Erros esperados (validação, rede, permissão) → `Failure` + mensagem ao usuário; **não** vão para o Crashlytics como crash.
- Mensagens ao usuário: claras, em português (via `flutter_i18n`), acionáveis; sem jargão técnico.
- Nunca mostre stack trace ou mensagem crua de exception na UI.

---

## 10. Segurança (reforço)

- Nunca logar/expor valores, CPF, e-mail, tokens ou qualquer PII.
- Segredos e tokens somente em `flutter_secure_storage`; nada hardcoded; usar `--dart-define-from-file`.
- Validar toda entrada na UI **e** nas Security Rules; o client nunca é confiável.
- Não confie em `DateTime.now()` do dispositivo para decisões de segurança ou de negócio críticas.
- Evite `WebView` com conteúdo não confiável; se necessário, restrinja origens e desative JavaScript quando possível.
- Deep links: **valide e sanitize** parâmetros antes de navegar ou executar ações; nunca execute ação financeira diretamente a partir de um deep link/push sem autenticação e confirmação.
- Bloqueio por biometria/PIN, ocultação no app switcher e detecção de root/jailbreak conforme definido no `copilot-instructions.md`.
- Mantenha dependências atualizadas e revise vulnerabilidades conhecidas periodicamente.

---

## 11. Internacionalização (`flutter_i18n`)

- Nenhuma string de UI hardcoded; sempre chaves de tradução.
- Chaves organizadas por feature e semânticas (`register.title`, `asset.empty_state`).
- Textos com plural/variáveis devem usar os recursos do pacote, nunca concatenação manual.
- Formatação de **moeda, número e data** centralizada (`design_system/formatters`), usando o símbolo, os separadores e as casas decimais da moeda (`coin_symbol`, `thousand_separator`, `decimal_separator`, `decimal_places`).
- Toda chave nova entra em `assets/languages/pt.json` **e** `en.json`.
- Considere expansão de texto em outros idiomas (layout não pode quebrar).

---

## 12. Testes

As regras de testes (estado atual, dependências, estrutura, prioridades e exemplos) estão em `.github/instructions/testing.instructions.md`. Ao criar ou alterar lógica, crie ou sugira os testes correspondentes conforme aquele arquivo.

---

## 13. Dependências (`pubspec.yaml`)

- **Não adicione pacotes sem perguntar.** Antes de propor, avalie: manutenção ativa, popularidade, licença, null-safety, compatibilidade com Flutter/Dart do projeto e suporte a Android + iOS.
- Prefira soluções da SDK/Flutter/Firebase já usados antes de adicionar pacote novo.
- Versões com caret (`^`); não use `any`.
- `dev_dependencies` separadas das de runtime.
- Remova dependências não usadas.
- Use `dependency_overrides` apenas temporariamente e documentado.
- Atualizações de major version exigem revisão e testes.

---

## 14. Git, commits e Pull Requests

- Commits em **inglês** no padrão **Conventional Commits**: `FEAT( assets ): add international portfolio list`.
- Commits **pequenos e atômicos**; um propósito por commit.
- PRs pequenos, com descrição do **o quê** e **porquê**, passos para testar e screenshots (light/dark) quando houver UI.
- Antes de abrir PR: `flutter analyze`, `flutter test`, `build_runner` atualizado e sem arquivos gerados desnecessários no diff.
- Nunca commitar segredos, `google-services.json`/`GoogleService-Info.plist` indevidos (siga a política do time), keystores ou arquivos `.env`.
- Revisão de código: priorize **corretude, segurança, legibilidade e testes** sobre preferências de estilo.

---

## 15. Anti-padrões — **NÃO fazer**

- ❌ `double` para valores monetários.
- ❌ `print()` / logs com dados sensíveis.
- ❌ Usar `BuildContext` em Cubit/Store (código novo) ou após `await` sem `context.mounted`.
- ❌ Acessar Firebase fora de `core/data/datasource`; vazar tipos Firebase para entities, use cases ou UI.
- ❌ Lógica de negócio em widgets ou no `build`.
- ❌ Métodos `_buildXxx()` retornando widgets.
- ❌ Imports relativos; editar arquivos gerados (`*.g.dart`, `*.config.dart`).
- ❌ `!` e `dynamic` desnecessários; `catch ( e ) {}` vazio.
- ❌ Strings de UI, cores, espaçamentos ou fontes hardcoded.
- ❌ `ListView( children: ... )` para listas grandes.
- ❌ Mutar objetos de estado existentes em vez de emitir novas instâncias.
- ❌ Esquecer `dispose()`/`close()` de controllers, subscriptions e reactions.
- ❌ Duas escritas financeiras independentes onde deveria haver `Transaction`/`WriteBatch`.
- ❌ Adicionar dependências ou refatorar código fora do escopo sem confirmar.
- ❌ Ignorar warnings do `flutter analyze` ou usar `// ignore:` sem justificativa em comentário.
- ❌ Persistir valores derivados (agregador de conta pai, pontuação de saúde financeira).
- ❌ Deduzir o código da moeda a partir do símbolo (`$` é ambíguo).
- ❌ Criar conta filha de outra filha, ou permitir excluir conta com saldo.
- ❌ Mensagens de saúde financeira julgadoras ou constrangedoras.

---

## 16. Checklist rápido de revisão (antes de responder/gerar código)

- [ ] Segue as camadas e o padrão existente do projeto?
- [ ] Estilo do time aplicado (`if ( cond ) {`, chaves sempre, early return)?
- [ ] Sem `!`, `dynamic`, `double` para dinheiro, `print`?
- [ ] Recursos descartados (`dispose`/`close`/cancel)?
- [ ] `context.mounted` / `isClosed` verificados após `await`?
- [ ] Estados loading / sucesso / vazio / erro tratados?
- [ ] Textos via `flutter_i18n`, tokens do tema, acessibilidade (`Semantics`)?
- [ ] Operações financeiras atômicas e idempotentes?
- [ ] Testes sugeridos/criados (inclusive casos de falha e bordas numéricas)?
- [ ] Lembrete do `build_runner` quando houver código gerado?
- [ ] Nenhuma dependência nova sem confirmação?