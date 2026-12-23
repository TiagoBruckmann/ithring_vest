@AGENTS.md
@.github/copilot-instructions.md
@docs/product-context.md

# Instruções específicas do Claude Code — IthringVest

> O `AGENTS.md` (comandos, limites, definição de pronto), o `.github/copilot-instructions.md`
> (arquitetura, stack, segurança) e o `docs/product-context.md` (regras de negócio e decisões de produto)
> são importados acima e valem para o Claude Code igualmente. Não duplique aqui o que já está neles.
>
> Ordem de precedência em caso de conflito: **pedido explícito do usuário → `docs/product-context.md` →
> `copilot-instructions.md` / `AGENTS.md` → `general.instructions.md` → boas práticas genéricas.**
> Se o código existente contradizer uma regra, **não "corrija" sozinho**: aponte a divergência e pergunte.

## Boas práticas gerais

Antes de escrever ou alterar código Dart, leia `.github/instructions/general.instructions.md`
(boas práticas de Dart, widgets, performance, Firebase e anti-padrões).
Antes de escrever ou alterar testes, leia `.github/instructions/testing.instructions.md`.
Antes de criar ou alterar qualquer código de saúde financeira (score, pilares, indicadores, classificação,
recomendações, histórico ou telas de score), leia `docs/financial-health-engine.md` e siga-o; as pendências
da seção 15.2 dele não têm regra — pergunte.
Para telas geradas a partir de prints, siga a seção 9 do `AGENTS.md` e use os mockups em `docs/mockups/`.

## Comportamento no Claude Code

- Responda sempre em **português**; código e comentários em **inglês**.
- Use **plan mode** (planeje antes de editar) em mudanças que toquem:
  esquema de dados do Firestore, coleções padrão populadas pelo `ithring_vest_liquibase`,
  cálculo/arredondamento/conversão de moeda, cotação (AwesomeAPI), pontuação de saúde financeira,
  hierarquia de contas, autenticação, App Check, `android/` e `ios/`.
- **Firestore Security Rules não são versionadas** (valem as do console do Firebase); a cópia local é o `firestore.rules`
  (ignorado pelo git). Se uma mudança exigir ajuste de regra, **atualize o `firestore.rules`** e **mencione na resposta
  final** o que mudou, para o usuário publicar no console.
- **Coleções padrão** (`coins`, `default_type_accounts`, `default_categories`, `payment_methods` e afins) são mantidas pelo
  repositório `ithring_vest_liquibase`. O app só lê. Se uma tarefa precisar de dado novo nelas, descreva a
  migration necessária e avise que ela deve ser feita no outro repositório.
- **Não rode `dart format .`** no projeto; o estilo do time (`if ( cond ) {`) é incompatível com o formatter.
- Após alterar classes anotadas (MobX, injectable), rode `dart run build_runner build --delete-conflicting-outputs`.
- Antes de dar uma tarefa como pronta, rode `flutter analyze` e `flutter test` e **relate a saída real**; se algo não
  puder ser executado, diga explicitamente.
- **Branch:** a padrão é a `dev`. Antes de editar qualquer arquivo, crie uma branch nova a partir da `dev` atualizada
  (`git checkout dev && git pull && git checkout -b <tipo>/<descricao>`); se já estiver numa branch de trabalho da tarefa, continue nela.
  PRs são abertos contra a `dev`.
- **Testes:** todo código novo ou alterado vem com testes unitários, widget, golden e de integração, mantendo **100%** de cobertura
  (`flutter test --coverage --exclude-tags golden` + `dart run tool/check_coverage.dart`).
- **Não faça commit nem push** sem pedido explícito. Quando pedirem commit, use Conventional Commits em inglês.
- Não adicione dependências ao `pubspec.yaml` sem perguntar (`mocktail` e `bloc_test` já estão disponíveis para testes).
- Ao encontrar **código legado** que viola as regras (ex.: dinheiro como `String` mascarada,
  `Session.globalContext` fora da UI), **não refatore fora do escopo**: não propague o padrão no código novo e
  sinalize ao final da resposta.
- Quando uma decisão nova de produto for tomada na conversa, **sugira a atualização** correspondente em
  `docs/product-context.md` (não edite sem confirmação).

## Subagentes

- **`flutter-code-reviewer`** (`.claude/agents/`): use depois de mudanças relevantes e antes de abrir PR.
  Somente leitura; devolve um parecer priorizado. Aplique as correções na conversa principal.
- **`flutter-test-writer`** (`.claude/agents/`): use para criar ou completar testes de código existente ou recém-alterado.
  Só escreve dentro de `test/`; nunca altera `lib/` nem o `pubspec.yaml`.