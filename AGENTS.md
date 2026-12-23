# AGENTS.md — IthringVest

Guia para agentes de IA (Claude Code, GitHub Copilot coding agent, agent mode e similares) que trabalham neste repositório.
Fica na **raiz** do projeto.

> Regras detalhadas estão em:
> - `docs/product-context.md` (regras de negócio e decisões de produto — **prevalece** em caso de conflito)
> - `.github/copilot-instructions.md` (projeto, arquitetura, segurança, stack)
> - `.github/instructions/general.instructions.md` (boas práticas de Flutter/Dart e UI)
> - `.github/instructions/testing.instructions.md` (testes)
> - `docs/financial-health-engine.md` (motor de saúde financeira: pilares, indicadores, pesos, faixas e histórico — **obrigatório** em qualquer mudança no score)
>
> Leia esses arquivos antes de alterar código. Este documento cobre **como trabalhar**: comandos, fluxo, limites e critérios de pronto.

---

## 1. Visão geral

**IthringVest** é um app financeiro Android/iOS de **saúde financeira e controle de patrimônio**: contas com hierarquia pai/filha, cartões de crédito, carteira de investimentos (nacional e internacional, multi-moeda com cotação via AwesomeAPI), lançamentos (despesa, receita, transferência, investimento), categorias de gasto (essenciais e não essenciais) e pontuação de saúde financeira.

- **Stack:** Flutter 3.50.4 / Dart 3.14.4 (DevTools 2.60.0) · MobX (estado global) + Cubit (estado local) · Firebase (Firestore, Auth, Performance, Crashlytics, Analytics, App Check, Storage) · OneSignal · `go_router` · `get_it` + `injectable` · `http` · `fpdart` · `file_picker` + `pdfrx` (leitura das notas de corretagem).
- **Repositórios:** `ithring_vest` (este app) e `ithring_vest_liquibase` (dados padrão e migrations, rodado manualmente pelo dono do projeto).
- **Sem API própria e sem Cloud Functions.** As regras das ações do usuário rodam no app; rotinas agendadas (categorias na virada do mês, débito da fatura) ficarão em Lambdas planejadas, fora deste repositório; Security Rules ficam no console do Firebase.
- **Domínio sensível:** dados financeiros. Segurança e precisão numérica vêm antes de velocidade.

---

## 2. Comandos

Rode sempre da raiz do projeto. O Flutter é global (sem FVM) e não há flavors.

```bash
# Dependências
flutter pub get

# Geração de código (MobX, injectable) — rode após alterar classes anotadas
dart run build_runner build --delete-conflicting-outputs

# Análise estática (deve terminar sem warnings)
flutter analyze

# Testes (test/ espelha lib/; veja testing.instructions.md)
flutter test                                   # unitários + widget + golden
flutter test --coverage --exclude-tags golden  # cobertura (igual à CI)
dart run tool/check_coverage.dart              # falha se a cobertura de lib/ < 100%
flutter test --tags golden                     # só goldens
flutter test --update-goldens --tags golden    # regenera goldens (só com intenção explícita)
flutter test integration_test                  # integration tests (precisa de emulador/dispositivo)

# Rodar o app
flutter run --dart-define-from-file=.env

# Build de release (com ofuscação)
# --no-tree-shake-icons: os ícones de contas e categorias vêm do Firestore (IconData não constante)
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --no-tree-shake-icons --dart-define-from-file=.env
flutter build ipa --release --obfuscate --split-debug-info=build/symbols --no-tree-shake-icons --dart-define-from-file=.env
```

Observações:

- O `pdfrx` compila código nativo no build (inclusive no `flutter test`) e baixa o PDFium: é preciso um compilador C (no Windows, Visual Studio Build Tools com C++). Sem ele, nenhum teste roda: declare isso em vez de contornar.
- `.env` é o arquivo local de `--dart-define`; ele **não** é versionado. Se não o encontrar, **não invente valores**: informe que precisa dele.
- **Não rode `dart format .`** no projeto inteiro. O estilo do time (`if ( cond ) {`) é incompatível com o formatter. Formate à mão apenas as linhas alteradas.
- Se o ambiente não tiver acesso ao Firebase, ao `build_runner` ou aos segredos, rode o que for possível (`analyze`, `test`) e declare claramente o que **não** pôde validar.

---

## 3. Estrutura do projeto (como ela é hoje)

```
lib/
├── core/
│   ├── data/
│   │   ├── datasource/      # <entity>_data_source.dart — contrato + Impl no mesmo arquivo (único lugar com Firebase)
│   │   ├── model/           # <entity>_model.dart — estende a Entity, fromJson/toJson
│   │   ├── repositories/    # <entity>_repo.dart — contrato `XRepo` + `XRepoImpl` no mesmo arquivo
│   │   └── exceptions/
│   ├── domain/
│   │   ├── entities/  enums/  failures/
│   │   ├── usecases/        # <entity>_use_case.dart — uma classe por entidade, um método por ação
│   │   └── source/          # infraestrutura: injection, mobx global, local storage, app_logs, crash, events, performance
│   ├── routes/  services/  utils/
├── design_system/
│   ├── style/               # app_images.dart, theme/ (AppColorsLight, AppColorsDark, themes.dart)
│   ├── formatters/          # CoinFormatter, FieldsFormatter
│   └── widgets/             # widgets compartilhados (inclui widgets/pages/ de conta e cartão)
├── modules/
│   └── <feature>/           # hoje: auth, dashboard, wallet, categories, releases, analysis, financial_health, settings
│       ├── routes/
│       └── app/             # pages, cubit/, widgets/
├── session.dart
└── main.dart
```

- Hoje **toda** a camada `data`/`domain` fica em `core/`; os módulos contêm apenas `app/` e `routes/`. **Siga esse padrão.** Se uma feature nova tiver dados que nenhum outro módulo usa, **pergunte** antes de criar `data/`/`domain/` dentro do módulo.
- Fluxo: `app → usecase → repo → data_source`. Cubit/MobX chamam **UseCase**, nunca Repo ou DataSource.
- `modules/*` importa `core/` e `design_system/`. `core/` e `design_system/` nunca importam `modules/`. Um módulo não importa outro.
  - Para navegar para outro módulo, use os paths de `core/routes/paths/<feature>_path.dart` (só constantes); os `GoRoute` ficam em `modules/<feature>/routes/<feature>_route.dart`.
  - Exceção (ponto de composição): `core/routes/router_register.dart` registra as rotas dos módulos e o `injection.config.dart` (gerado) registra os cubits.
- Firebase e HTTP **somente** em `core/data/datasource` (exceção: wrappers de infraestrutura em `core/domain/source/`).
- Estado **global** → MobX (`core/domain/source/local/mobx`). Estado **local** (tela/feature) → Cubit.
- `test/` **espelha** `lib/`; mocks, fixtures e helpers compartilhados ficam em `test/helpers/`.

---

## 4. Fluxo de trabalho do agente

0. **Crie a branch.** A branch padrão é a **`dev`**. Antes de alterar qualquer arquivo, atualize a `dev` e crie uma branch nova a partir dela (`git checkout dev && git pull && git checkout -b <tipo>/<descricao>`, ex.: `feat/launches`, `fix/wallet-order`, `test/full-coverage`). Nunca desenvolva direto na `dev` nem na `master`.
1. **Entenda antes de codar.** Leia os arquivos vizinhos e o `docs/product-context.md`; procure uma feature parecida para seguir o mesmo padrão.
2. **Planeje em poucas linhas** quando a tarefa tocar mais de um arquivo ou camada.
3. **Faça a menor mudança que resolve o problema.** Não refatore, renomeie ou reformate código fora do escopo.
4. **Implemente a estrutura completa** de uma feature nova: datasource + model + repo + use case + Cubit/MobX + UI + testes (unitários, widget, golden e integração).
5. **Valide**: `flutter analyze`, `flutter test`, `flutter test --coverage --exclude-tags golden` + `dart run tool/check_coverage.dart` (e `build_runner` se houver código gerado).
6. **Reporte**: o que mudou, o que foi validado, o que **não** foi validado, suposições e código legado encontrado que viola as regras.

Em caso de ambiguidade que afete regra de negócio, segurança ou dados financeiros, **pergunte** em vez de assumir. Itens marcados como _(em aberto)_ no `product-context.md` **não têm regra**: não invente uma.

---

## 5. Limites

### ✅ Sempre

- Seguir os padrões existentes e as regras dos arquivos de instrução.
- Responder em **português**; código e comentários em **inglês**; commits em inglês (Conventional Commits).
- Dinheiro em `int`, convertido sempre pelo `CoinFormatter`, acompanhado do **código ISO** (`coin_acronym`) para cotação/conversão e de `decimal_places` para exibição — o símbolo (`coin_symbol`) é só exibição; datas em ISO 8601 **UTC**.
- Textos de UI via `flutter_i18n` (`assets/languages/pt.json` **e** `en.json`); cores pelo tema (`AppColorsLight`/`AppColorsDark` via `Theme`).
- Tratar loading, sucesso, vazio e erro; verificar `context.mounted` e `isClosed` após `await`.
- Criar ou atualizar testes junto com o código (veja `testing.instructions.md`).
- Lembrar de rodar `build_runner` quando alterar código anotado.
- Quando uma mudança exigir ajuste nas Firestore Security Rules, atualizar o `firestore.rules` (cópia local, ignorada pelo git) e mencionar na resposta final o que mudou, para o usuário publicar no console.

### ⚠️ Pergunte antes

- Adicionar, remover ou atualizar dependências (`pubspec.yaml`). `mocktail`, `bloc_test`, `fake_cloud_firestore`, `firebase_auth_mocks`, `firebase_core_platform_interface` e `integration_test` já estão nas `dev_dependencies`; qualquer outra exige aprovação.
- Mudar o esquema de dados do Firestore (compatibilidade com o `ithring_vest_liquibase`). O app **ainda não foi lançado** e não há dados reais: hoje não é preciso compatibilidade com documentos antigos. Depois do lançamento, todo campo novo exige migration no liquibase ou leitura com valor padrão.
- Qualquer mudança que exija nova regra no Firestore Security Rules (ficam só no console) ou dado novo nas coleções padrão (feito no liquibase).
- Alterar configuração do Firebase/App Check/OneSignal, `analysis_options.yaml`, CI (GitHub Actions), `android/` ou `ios/`.
- Mudar regras de cálculo financeiro, arredondamento, conversão de moeda, estratégia de cotação ou fórmula da pontuação.
- Refatorar código legado (ex.: valores de `AccountEntity`/`CardEntity` como `String` mascarada, `Session.globalContext` no `FieldsValidationUtils`).
- Refatorações amplas ou renomeações em massa.

### 🚫 Nunca

- Usar `double` para valores monetários em código novo.
- Logar, expor ou enviar para Analytics/Crashlytics/OneSignal: valores financeiros, CPF, e-mail, tokens ou qualquer PII.
- Commitar segredos, keystores, arquivos `.env`/de `--dart-define` ou credenciais.
- Editar arquivos gerados (`*.g.dart`, `*.config.dart`, `firebase_options.dart`).
- Acessar Firebase fora de `core/data/datasource` ou vazar tipos do Firebase para entities, use cases ou UI.
- Escrever nas coleções padrão (`coins`, `default_type_accounts`, `default_categories`, `payment_methods`) a partir do app.
- Usar `BuildContext` ou `Session.globalContext` em Cubit/Store novos.
- Escrever duas operações financeiras independentes onde deveria haver `Transaction` ou `WriteBatch`.
- Persistir valores derivados que o produto define como calculados em tempo de execução (agregador de conta pai, pontuação — exceto o histórico mensal da saúde financeira em `financial_health`, que é um registro da avaliação, nunca relido como valor atual).
- Implementar escopo de V2 (passivos, bens móveis/imóveis) ou monetização sem pedido explícito.
- Desabilitar App Check ou contornar a validação de entrada para "fazer funcionar".
- Silenciar warnings com `// ignore:` sem justificativa em comentário.
- Rodar `dart format` em arquivos inteiros ou no projeto todo.

---

## 6. Estilo de código (resumo)

- Espaço **dentro dos parênteses** em estruturas de controle e declarações de função; **chaves sempre**:

```dart
if ( isActive ) {
  return;
}

Future<void> loadAccounts( String userId ) async {
  // ...
}
```

- `final` por padrão; evitar `dynamic` e `!`; early return; named parameters com 3+ parâmetros.
- Imports sempre `package:ithring_vest/...` (lint `always_use_package_imports`); uma classe pública por arquivo (exceto contrato + Impl de repo/datasource, que ficam juntos).
- Nomes de arquivo: `<entity>_data_source.dart`, `<entity>_model.dart`, `<entity>_repo.dart`, `<entity>_use_case.dart`, `<entity>_entity.dart`, `<feature>_cubit.dart`, `<feature>_state.dart`, `<entity>_mobx.dart`.
- Estados de Cubit: `abstract class XState extends Equatable` com subclasses `XInitialState`, `XLoadingState`, `XSuccessState`, `XErrorState` (padrão de `login_state.dart`).
- Prefira classes `StatelessWidget` a métodos `_buildXxx()`; use `const`.

---

## 7. Definição de pronto

Uma tarefa só está pronta quando:

- [ ] `flutter analyze` passa sem warnings.
- [ ] `flutter test` passa e há testes novos para o código novo — **unitários, widget, golden (light e dark) e integração** — incluindo falhas e bordas numéricas.
- [ ] Cobertura de linhas de **100%** em `lib/` (`dart run tool/check_coverage.dart`; exclui só `*.g.dart`, `*.config.dart`, `firebase_options.dart` e `main.dart`).
- [ ] Trabalho feito numa branch criada a partir da `dev`, com PR aberto contra a `dev`.
- [ ] Código gerado atualizado (`build_runner`) e sem edição manual de arquivos gerados.
- [ ] Nenhum dado sensível em logs, eventos ou notificações.
- [ ] Regras de `docs/product-context.md` respeitadas (hierarquia de contas, exclusão com saldo, moeda, cotação, pontuação).
- [ ] Textos via `flutter_i18n` em `pt.json` e `en.json`, acessibilidade (`Semantics`, alvos ≥ 48 dp) e tema light/dark verificados.
- [ ] Nenhuma dependência nova sem aprovação.
- [ ] Regras de Firestore ou migrations do liquibase necessárias foram **descritas** para o usuário aplicar.
- [ ] A descrição do PR lista mudanças, validações feitas, suposições e pontos que exigem atenção.

---

## 8. Pull Requests e commits

- **Branch padrão: `dev`.** Toda mudança nasce numa branch nova criada a partir da `dev` atualizada e volta por PR para a `dev`. A `master` só recebe merge da `dev` (release). Nunca commite direto na `dev` nem na `master`.
- Nome da branch: `<tipo>/<descricao-curta>` em inglês (`feat/`, `fix/`, `refactor/`, `test/`, `docs/`, `chore/`).
- Branches e commits pequenos e focados; **Conventional Commits** em inglês (`FEAT( accounts ): ...`, `FIX( wallet ): ...`).
- Título do PR no mesmo padrão. Descrição com: **o quê**, **por quê**, **como testar** e screenshots (light e dark) quando houver UI.
- Destaque no PR qualquer mudança em segurança, esquema do Firestore, regras a aplicar no console, migrations do liquibase, dependências ou regras financeiras.
- Não inclua no diff arquivos gerados desnecessários, formatações em massa ou mudanças alheias à tarefa.

---

## 9. Implementando telas a partir de prints

Mockups de referência (tema escuro) ficam em `docs/mockups/`. Quando receber uma imagem de design:

1. Descreva a estrutura que identificou e liste o que **não** dá para inferir (fontes, cores exatas, estados, comportamento) — pergunte em vez de inventar.
2. Reutilize widgets de `design_system/widgets` e mapeie cores para `AppColorsLight`/`AppColorsDark` via `Theme`. Tokens de espaçamento, raio e tipografia **ainda não existem**: se precisar, sinalize e proponha criá-los em `design_system/style/theme`.
3. Adapte para telas menores, fonte ampliada e **light e dark** (o print mostra só o dark); não copie medidas fixas do print.
4. Implemente também loading, vazio e erro, mesmo que o print mostre só o sucesso.
5. Informe as divergências entre o print e o resultado.

---

## 10. Em caso de dúvida

Priorize, nesta ordem: **segurança dos dados → correção financeira → regras do `product-context.md` → consistência com o código existente → simplicidade → performance**. Se uma instrução do usuário conflitar com estes arquivos, **avise e proponha a alternativa** antes de prosseguir.