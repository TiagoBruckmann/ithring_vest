# AGENTS.md — IthiringVest

Guia para agentes de IA (GitHub Copilot coding agent, agent mode e similares) que trabalham neste repositório.
Coloque este arquivo na **raiz** do projeto.

> Regras detalhadas de arquitetura, estilo e stack estão em:
> - `.github/copilot-instructions.md` (projeto, arquitetura, segurança, stack)
> - `.github/instructions/*.instructions.md` (boas práticas de Flutter/Dart e UI)
>
> Leia esses arquivos antes de alterar código. Este documento cobre **como trabalhar**: comandos, fluxo, limites e critérios de pronto.

---

## 1. Visão geral

**IthiringVest** é um app financeiro Android/iOS de **controle de patrimônio**: carteira (ativos, passivos, bens móveis e imóveis, carteira nacional e internacional, cotação de moedas), lançamentos (receita, despesa, transferência, investimento) e categorias de gasto (essenciais e não essenciais).

- **Stack:** Flutter 3.47.5 / Dart 3.13.4 · MobX (estado global) + Cubit (estado local) · Firebase (Firestore, Auth, Performance, Crashlytics, Analytics, App Check) · OneSignal · `go_router` · `get_it` + `injectable` · `http`.
- **Arquitetura:** Clean Architecture, feature-first, single package (`lib/`).
- **Domínio sensível:** dados financeiros. Segurança e precisão numérica vêm antes de velocidade.

---

## 2. Comandos

Rode sempre da raiz do projeto. O Flutter é global (sem FVM) e não há flavors.

```bash
# Dependências
flutter pub get

# Geração de código (MobX, injectable, etc.) — rode após alterar classes anotadas
dart run build_runner build --delete-conflicting-outputs

# Análise estática (deve terminar sem warnings)
flutter analyze

# Testes
flutter test
flutter test --coverage

# Rodar o app
flutter run --dart-define-from-file=.env

# Build de release (com ofuscação)
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=.env
flutter build ipa --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=.env
```

Observações:

- `.env` é o arquivo local de `--dart-define` do time; ele **não** é versionado. Se você não o encontrar, **não invente valores**: informe que precisa dele.
- **Não rode `dart format .`** no projeto inteiro. O estilo do time (`if ( cond ) {`) é incompatível com o formatter e ele reescreveria o repositório todo. Formate à mão apenas as linhas que você alterou.
- Se o ambiente não tiver acesso ao Firebase, a `build_runner` ou aos segredos, rode o que for possível (`analyze`, `test`) e declare claramente o que **não** pôde validar.

---

## 3. Estrutura do projeto

```
lib/
├── core/        # di, error, network, router, theme, services, utils, widgets
├── features/
│   └── <feature>/
│       ├── data/          # datasources (Firebase/HTTP), models, repositories_impl
│       ├── domain/        # entities, contratos de repository, usecases
│       └── presentation/  # cubit, stores (MobX), pages, widgets
└── main.dart
test/          # espelha lib/
```

- Dependências fluem para dentro: `presentation → domain ← data`.
- Firebase e HTTP **somente** em `data/datasources`.
- `domain` pode usar o SDK do Flutter, mas **nunca** Firebase.
- Estado **global** → MobX. Estado **local** (tela/feature) → Cubit.

---

## 4. Fluxo de trabalho do agente

1. **Entenda antes de codar.** Leia os arquivos vizinhos e procure uma feature parecida para seguir o mesmo padrão.
2. **Planeje em poucas linhas** quando a tarefa tocar mais de um arquivo ou camada.
3. **Faça a menor mudança que resolve o problema.** Não refatore, renomeie ou reformate código fora do escopo.
4. **Implemente a estrutura completa** de uma feature nova: `data` + `domain` + `presentation` + testes.
5. **Valide**: `flutter analyze` e `flutter test` (e `build_runner` se houver código gerado).
6. **Reporte**: o que mudou, o que foi validado, o que **não** foi validado e quaisquer suposições.

Em caso de ambiguidade que afete regra de negócio, segurança ou dados financeiros, **pergunte** em vez de assumir.

---

## 5. Limites

### ✅ Sempre

- Seguir os padrões existentes e as regras dos arquivos de instrução.
- Responder e comentar a explicação em **português**; escrever código e comentários em **inglês**; commits em inglês (Conventional Commits).
- Usar `int` (unidade menor) + `currencyCode` para dinheiro; datas em ISO 8601 **UTC**.
- Textos de UI via `flutter_i18n`; tokens de tema (`AppColors`, `AppSpacing`, `AppTextStyles`, `AppRadius`).
- Tratar loading, sucesso, vazio e erro; verificar `context.mounted` e `isClosed` após `await`.
- Criar ou atualizar testes junto com o código.
- Lembrar de rodar `build_runner` quando alterar código anotado.

### ⚠️ Pergunte antes

- Adicionar, remover ou atualizar dependências (`pubspec.yaml`).
- Alterar `firestore.rules`, índices do Firestore, Cloud Functions ou configuração do Firebase/App Check/OneSignal.
- Mudar o esquema de dados do Firestore (compatibilidade com versões antigas do app).
- Alterar `analysis_options.yaml`, configuração de CI (GitHub Actions), `android/` ou `ios/` (build, permissões, assinatura).
- Mudar regras de cálculo financeiro, arredondamento ou conversão de moeda.
- Refatorações amplas ou renomeações em massa.

### 🚫 Nunca

- Usar `double` para valores monetários.
- Logar, expor ou enviar para Analytics/Crashlytics/OneSignal: valores financeiros, CPF, e-mail, tokens ou qualquer PII.
- Commitar segredos, keystores, arquivos `.env`/de `--dart-define` ou credenciais.
- Editar arquivos gerados (`*.g.dart`, `*.config.dart`, `*.freezed.dart`).
- Acessar Firebase fora de `RemoteDataSource` ou vazar tipos do Firebase para `domain`/`presentation`.
- Usar `BuildContext` em Cubit/Store novos.
- Escrever duas operações financeiras independentes onde deveria haver `Transaction` ou `WriteBatch`.
- Desabilitar App Check, relaxar Security Rules ou contornar a validação de entrada para "fazer funcionar".
- Silenciar warnings com `// ignore:` sem justificativa em comentário.
- Rodar `dart format` em arquivos inteiros ou no projeto todo.

---

## 6. Estilo de código (resumo)

- Espaço **dentro dos parênteses** em estruturas de controle e declarações de função; **chaves sempre**:

```dart
if ( isActive ) {
  return;
}

Future<void> loadAssets( String userId ) async {
  // ...
}
```

- `final` por padrão; evitar `dynamic` e `!`; early return; named parameters com 3+ parâmetros.
- Imports sempre `package:`; uma classe pública por arquivo; `snake_case` com sufixo de tipo (`_cubit`, `_store`, `_repository_impl`).
- Estados de Cubit: `abstract class XState extends Equatable` com subclasses.
- Prefira classes `StatelessWidget` a métodos `_buildXxx()`; use `const`.

---

## 7. Definição de pronto

Uma tarefa só está pronta quando:

- [ ] `flutter analyze` passa sem warnings.
- [ ] `flutter test` passa; há testes novos para o código novo (incluindo casos de falha e bordas numéricas).
- [ ] Cobertura de `domain` e `data` mantida em **≥ 80%**.
- [ ] Código gerado atualizado (`build_runner`) e sem edição manual de arquivos gerados.
- [ ] Nenhum dado sensível em logs, eventos ou notificações.
- [ ] Textos via `flutter_i18n`, acessibilidade (`Semantics`, alvos ≥ 48 dp) e tema light/dark verificados.
- [ ] Nenhuma dependência nova sem aprovação.
- [ ] A descrição do PR lista mudanças, validações feitas, suposições e pontos que exigem atenção.

---

## 8. Pull Requests e commits

- Branches e commits pequenos e focados; **Conventional Commits** em inglês (`FEAT( assets ): ...`, `FIX( entries ): ...`).
- Título do PR no mesmo padrão. Descrição com: **o quê**, **por quê**, **como testar** e screenshots (light e dark) quando houver UI.
- Destaque no PR qualquer mudança em segurança, Firestore (regras, índices, esquema), dependências ou regras financeiras.
- Não inclua no diff arquivos gerados desnecessários, formatações em massa ou mudanças alheias à tarefa.

---

## 9. Implementando telas a partir de prints

Quando receber uma imagem de design:

1. Descreva a estrutura que identificou e liste o que **não** dá para inferir (fontes, cores exatas, estados, comportamento) — pergunte em vez de inventar.
2. Reutilize widgets de `design_system/widgets` e mapeie cores/espaçamentos para os **tokens existentes**; se faltar um token, sinalize e proponha criá-lo em `design_system/style/theme`.
3. Adapte para telas menores, fonte ampliada e dark mode; não copie medidas fixas do print.
4. Implemente também loading, vazio e erro, mesmo que o print mostre só o sucesso.
5. Informe as divergências entre o print e o resultado.

---

## 10. Em caso de dúvida

Priorize, nesta ordem: **segurança dos dados → correção financeira → consistência com o código existente → simplicidade → performance**. Se uma instrução do usuário conflitar com este arquivo ou com os de `.github/`, **avise e proponha a alternativa** antes de prosseguir.