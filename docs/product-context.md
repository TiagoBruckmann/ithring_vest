# Contexto de produto — IthringVest

> Decisões de produto e regras de negócio definidas fora do código.
> Complementa o `AGENTS.md` e o `.github/copilot-instructions.md` (que cobrem stack, arquitetura e estilo).
> Em caso de conflito com o código atual, **pergunte antes de alterar**.
> Itens marcados como _(em aberto)_ ainda não têm regra definida: não invente uma, pergunte.

## 1. Identidade e direção

- Projeto pessoal que será publicado nas lojas (Android/iOS). Futuramente, se houver mercado, terá níveis de usuário e monetização — **não** implemente isso agora.
- Repositórios:
    - `ithring_vest` — o app.
    - `ithring_vest_liquibase` — popula configurações/tabelas padrão e executa migrations (atualização de valores, novas tabelas etc.). Rodado **manualmente** pelo dono do projeto.

## 2. Dois eixos do produto

1. **Saúde financeira** — mostrar a situação do usuário com pontuação, níveis e mensagens construtivas.
2. **Gestão financeira e investimentos** — organizar contas, subcontas e ativos em estrutura hierárquica.

Objetivo: ajudar o usuário a entender a situação financeira e decidir melhor, **sem julgamentos nem mensagens desmotivadoras**.

## 3. Moedas e cotação

- As moedas aparecem em várias tabelas com os campos:
    - `coin_symbol` — símbolo de exibição (ex.: `R$`)
    - `symbol` — código da moeda (ex.: `BRL`)
    - `thousand_separator` e `decimal_separator`
- A cotação é buscada pelo **`symbol`**, nunca pelo `coin_symbol`.
- Fonte da cotação: **API Brapi**, chamada inicialmente direto do app.
- Valores monetários em **`int` (centavos)**. Não existe campo de casas decimais por moeda.
- Patrimônio é sempre exibido na **moeda padrão do usuário**, convertido pela cotação do momento.
- Estratégia de atualização da cotação: _(em aberto)_. A versão antiga atualiza a cada abertura da tela "Contas", gerando chamadas desnecessárias — **não replique esse comportamento**.

## 4. Contas

- Hierarquia **1 pai → N filhas**. Uma conta só pode ter um pai e **não existe filha de filha**.
- Conta pai mostra:
    - o próprio saldo;
    - um **agregador** (pai + filhas), **calculado em tempo de execução**, não armazenado no banco.
- Tipos de conta são **fixos** e definidos no `ithring_vest_liquibase`.
- **Não é permitido excluir** conta (independente, pai ou filha) que tenha saldo.
- Textos de interface definidos para o cadastro (via `flutter_i18n`):
    - campo: "Conta pai (opcional)"
    - placeholder: "Nenhuma — conta independente"
    - texto auxiliar: "Selecione uma conta para criar uma subconta"
- Sem conta pai selecionada → conta independente. Com conta pai → subconta.
- A hierarquia deve continuar compreensível depois do cadastro (identificar a conta superior e o relacionamento).

## 5. Lançamentos e investimentos

- Tela de registro com **4 abas**: Despesa, Receita, Transferência e Investimento.
- Lançamento de **Investimento** atualiza **quantidade** e **preço médio** do ativo.
- Classes de ativo: ações, FIIs, ETFs, renda fixa, cripto, internacionais e outras definidas no `ithring_vest_liquibase`.
- Transferência entre contas de **moedas diferentes é permitida**, usando a taxa de conversão da Brapi.
- Dados exibidos por ativo: ticker/identificação, quantidade, preço médio, preço atual e saldo.
- Conta de investimentos pode ter vários ativos (área expansível). Estado vazio "Ativos (0)" deve ser visualmente distinto.
- Lançamentos recorrentes/parcelados: existirão, regras _(em aberto)_.
- Passivos e bens móveis/imóveis: ficam para a **V2** — não implemente agora.

## 6. Cartões e categorias

- Cartão de crédito com fatura, fechamento/vencimento e limite **já existe** neste repositório — reutilize.
- Bloquear/desbloquear cartão é **controle interno** do app. **Não há integração com bancos.**
- Limite de categoria é **mensal**; **não gera alertas**, mas altera as mensagens da saúde financeira.
- Categorias de gasto: essenciais e não essenciais.

## 7. Saúde financeira

- Indicadores: reserva de emergência, proporção de gastos essenciais/não essenciais, endividamento e taxa de investimento.
- Escala **0–100** com **3 níveis**: Bom, No caminho e Ruim.
- Pontuação calculada **no app**, sempre que os dados do usuário são buscados (não no banco nem em back-end).
- Fórmula, pesos e faixas de cada nível: _(em aberto)_.
- Comunicação: motivacional, construtiva e acessível; nunca julgadora ou constrangedora; foco em oportunidades de melhoria.

## 8. Infraestrutura

- **Não há Cloud Functions.** Ignore referências a Cloud Functions nas instruções genéricas.
- Firestore Rules existem para controle de acesso, mas ficam **só no console do Firebase** (não há arquivo no repositório).
- `flutter_masked_text2` e todos os pacotes atuais do `pubspec.yaml` continuam na stack.

## 9. Estado atual

- Nenhum módulo está pronto de fato.
- Trabalho em andamento: alterar o módulo `auth` para usar **widgets compartilhados** de criação/atualização de **conta** e **cartão de crédito**, que também serão usados fora do fluxo de register.

## 10. Referências visuais

Mockups (tema escuro) em `docs/mockups/`:
`login_dark.png`, `dashboard_dark.png`, `carteira_dark.png`, `lançamentos_dark.png`.
Ao gerar telas, siga a seção 9 do `AGENTS.md`.