@AGENTS.md
@.github/copilot-instructions.md
@docs/product-context.md

# Instruções específicas do Claude Code — IthringVest

> O `AGENTS.md` (comandos, limites, definição de pronto) e o `.github/copilot-instructions.md`
> (arquitetura, stack, segurança) são importados acima e valem para o Claude Code igualmente.
> Não duplique aqui o que já está neles.

## Boas práticas gerais

Antes de escrever ou alterar código Dart, leia `.github/instructions/general.instructions.md`
(boas práticas de Dart, widgets, performance, Firebase, testes e anti-padrões).
Para telas geradas a partir de prints, siga também a seção 9 do `AGENTS.md`.

## Comportamento no Claude Code

- Responda sempre em **português**; código e comentários em **inglês**.
- Use **plan mode** (planeje antes de editar) em mudanças que toquem: `firestore.rules`, índices do Firestore,
  esquema de dados, Cloud Functions, cálculo/arredondamento/conversão de moeda, autenticação, App Check, `android/` e `ios/`.
- **Não rode `dart format .`** no projeto; o estilo do time (`if ( cond ) {`) é incompatível com o formatter.
- Após alterar classes anotadas (MobX, injectable), rode `dart run build_runner build --delete-conflicting-outputs`.
- Antes de dar uma tarefa como pronta, rode `flutter analyze` e `flutter test` e **relate a saída real**; se algo não
  puder ser executado, diga explicitamente.
- **Não faça commit nem push** sem pedido explícito. Quando pedirem commit, use Conventional Commits em inglês.
- Não adicione dependências ao `pubspec.yaml` sem perguntar.

## Revisão de código

Use o subagente **`flutter-code-reviewer`** (em `.claude/agents/`) depois de mudanças relevantes e antes de abrir PR.
Ele é somente leitura e devolve um parecer priorizado; aplique as correções na conversa principal.