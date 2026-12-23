# Contexto de produto — IthringVest

> Decisões de produto e regras de negócio definidas fora do código.
> Complementa o `AGENTS.md` e o `.github/copilot-instructions.md` (que cobrem stack, arquitetura e estilo).
> Em caso de conflito com o código atual, **pergunte antes de alterar**.
> Itens marcados como _(em aberto)_ ainda não têm regra definida: não invente uma, pergunte.

## 1. Identidade e direção

- Nome correto: **IthringVest**; nome do package Dart: `ithring_vest`. A grafia "IthiringVest" é um erro de digitação antigo.
- Projeto pessoal que será publicado nas lojas (Android/iOS). Futuramente, se houver mercado, terá níveis de usuário e monetização — **não** implemente isso agora.
- **O app ainda não foi lançado:** não existem usuários nem dados reais. Não é preciso manter compatibilidade com documentos ou versões antigas — os Models leem os campos obrigatórios com cast obrigatório. Essa regra muda quando o app for publicado (a partir daí, mudança de esquema exige migration no liquibase).
- Repositórios:
  - `ithring_vest` — o app.
  - `ithring_vest_liquibase` — popula configurações/tabelas padrão e executa migrations (atualização de valores, novas tabelas etc.). Rodado **manualmente** pelo dono do projeto.

## 2. Dois eixos do produto

1. **Saúde financeira** — mostrar a situação do usuário com pontuação, níveis e mensagens construtivas.
2. **Gestão financeira e investimentos** — organizar contas, subcontas e ativos em estrutura hierárquica.

Objetivo: ajudar o usuário a entender a situação financeira e decidir melhor, **sem julgamentos nem mensagens desmotivadoras**.

## 3. Moedas e cotação

- Moedas cadastradas na coleção `coins` (mantida pelo `ithring_vest_liquibase`) com os campos:
  - `acronym` — código ISO (ex.: `BRL`)
  - `symbol` — símbolo de exibição (ex.: `R$`)
  - `name`, `thousand_separator`, `decimal_separator` e `decimal_places` (BRL/USD = 2, JPY = 0)
- Nos documentos do usuário (`users`, `accounts`, `categories`, `cards`), a moeda é copiada da `coins` no momento da criação: `coin_acronym`, `coin_symbol`, `thousand_separator`, `decimal_separator` e `decimal_places`.
  - Cartão usa a moeda da **conta vinculada**.
  - Categorias padrão (`default_categories`) vêm com moeda vazia; a cópia do usuário é gravada com a moeda principal dele.
- A moeda de uma conta **não pode ser trocada** depois de criada (exigiria conversão do saldo).
- `default_type_accounts.decimal_places` é a **precisão da quantidade** do ativo (BTC = 8, ETH = 18, USDC = 6), não da moeda.
- A moeda é sempre identificada pelo **código ISO** (`coin_acronym`), nunca pelo símbolo (o símbolo é ambíguo: `$` vale para USD, CAD, AUD…).
- Fonte da cotação: **AwesomeAPI** (`https://economia.awesomeapi.com.br`), chamada direto do app. URL em
  `AWESOME_API_URL` e chave **opcional** em `AWESOME_API_KEY` (`--dart-define`, `EnvSettings.quoteApiUrl` /
  `quoteApiKey`), enviada no header `x-api-key`. Sem chave o app chama mesmo assim (respostas com cache de até 1 min
  e limite de uso menor); com chave, 100 mil requisições/mês. Risco aceito: a chave vai no binário.
  (A Brapi foi abandonada: o plano gratuito não inclui câmbio nem cripto.)
  - pares disponíveis: `GET /json/available` — **um par inexistente derruba a requisição inteira** (404
    `CoinNotExists`), por isso o app só pede pares que estão nessa lista;
  - câmbio e cripto atuais: `GET /json/last/USD-BRL,BTC-BRL,...` (`bid`), **uma requisição** para todos os pares;
  - fechamento do mês: `GET /json/daily/{par}/1?start_date=yyyyMMdd&end_date=yyyyMMdd` (último `bid` do mês, **não**
    é PTAX), **uma requisição por par**.
  - **Cobertura:** nem todo par existe (ex.: JPY→GBP, CAD→CHF, INR→JPY). Quando só o par contrário existe, a taxa é o
    **inverso (1 ÷ taxa)**, calculado com `BigInt` e arredondamento half-even na 8ª casa (`QuoteConverter.invertRate`);
    sem nenhum dos dois, o par fica **sem cotação**. O inverso arredonda duas vezes (taxa e centavo); a diferença só
    aparece em valores muito altos.
  - **Cripto:** só **BTC e ETH**, cotados só em **BRL, USD e EUR** (preço = `bid` do par `BTC-BRL`). **USDC não
    existe** na AwesomeAPI: conta USDC (e cripto em outra moeda, ex.: BTC em JPY) fica sem valor de mercado e usa o
    `amount`. Preço de cripto nunca é invertido.
  - 401/403/429/timeout/resposta inválida = **sem cotação** (o app volta ao comportamento sem cotação, sem toast).
  - Ativos da B3 (ações/FIIs/ETFs) não existem na AwesomeAPI.
- Valores monetários persistidos em **`int`**, convertidos pelo `CoinFormatter`:
  - o `int` é sempre valor × 100, para qualquer moeda; `decimal_places` controla só a **precisão de exibição** (JPY é exibido sem casas e sem separador decimal);
  - o parse de valores mascarados usa os **separadores da moeda do documento** (`maskToInt(value, thousandSeparator:, decimalSeparator:)`);
  - a conversão texto → `int` é feita com aritmética inteira (sem erro de `double`: `R$ 19,99` → `1999`) e **trunca** o que passar da 2ª casa decimal;
  - **valor máximo: 999.999.999.999,99** em qualquer moeda (`CoinFormatter.maxAmountInCents`). Os campos de valor (saldo da conta, limite do cartão e da categoria) mostram "valor acima do máximo"; o `CoinFormatter` nunca devolve 0 nem valor negativo por estouro (lança `FormatException`). O campo mascarado (`flutter_masked_text2`) já ignora dígitos acima do teto;
  - valores negativos (ex.: saldo negativo) são exibidos com o sinal antes do símbolo (`-R$ 500,00`) e lidos de volta pelo `maskToInt` preservando o sinal;
  - armazenar na menor unidade real de cada moeda (JPY sem centavos) _(em aberto)_.
- **Com cotação** (pela taxa do par, sempre pelo código ISO):
  - o patrimônio é exibido na **moeda padrão do usuário**, convertido pela cotação do momento, com a hora da cotação
    ("Cotação das HH:mm");
  - o agregador da conta pai soma as filhas de outra moeda **convertidas para a moeda do pai**;
  - a saúde financeira e o mês corrente da análise somam categorias e reserva de outras moedas convertidas para a
    moeda do usuário.
- **Carteira:** mostra a hora da cotação no topo ("Cotação das HH:mm" ou "Cotação indisponível") e, em toda conta
  (independente, pai, subconta ou ativo) que precisa de cotação:
  - moeda diferente da do usuário → "Cotação atual: 1 USD = R$ x" (taxa do par para a moeda do usuário);
  - cripto → "Preço atual: 1 BTC = R$ x" (preço de uma unidade na moeda da conta);
  - sem cotação para o par/preço → "Indisponível". Contas na moeda do usuário e que não são cripto não mostram nada.
- **Sem cotação para um par** (falha, plano sem o módulo, par não suportado), aquele valor **não é somado**:
  - o agregador da conta pai deixa de fora a filha;
  - no patrimônio, a moeda aparece separada, na própria moeda (com o aviso "Cotação indisponível");
  - a saúde financeira ignora categorias e reserva naquela moeda.
- **Atualização:** só em memória (`QuoteMobx`), buscada ao carregar os dados do usuário (dashboard) e reaproveitada
  por **1 hora** (`QuoteMobx.ttl`). Abrir uma tela não busca de novo; o pull-to-refresh só busca se o TTL venceu, se
  apareceu uma moeda/cripto nova ou se a última tentativa falhou. Nada é persistido; o logout limpa.
- **Arredondamento:** a cotação é guardada como inteiro escalado (8 casas, o excedente é truncado) e a conversão usa
  aritmética inteira (`BigInt`) com **arredondamento bancário (half-even)** no centavo, num único ponto
  (`QuoteConverter`). Resultado acima do valor máximo é tratado como "sem cotação".
- **Cripto** (`bitcoin`, `ethereum`, `usdc`): o tipo de conta tem `crypto_ticker` (`BTC`, `ETH`, `USDC`), copiado
  para a conta na criação. O valor da conta é o **valor de mercado** = quantidade (`qtd_stock`) × preço na moeda da
  conta, calculado em tempo de execução e **nunca persistido**; sem preço usa o `amount`. O `amount` digitado continua
  gravado e aparece como "Valor aplicado". A quantidade é digitada com min(`decimal_places` do tipo, 8) casas e
  continua `double`.

## 4. Contas

- Hierarquia **1 pai → N filhas**. Uma conta só pode ter um pai e **não existe filha de filha**.
  - Só contas independentes podem ser escolhidas como pai; uma conta nunca é pai dela mesma.
  - Se a conta pai não estiver visível (ex.: bloqueada), a filha aparece como conta independente.
- Conta pai mostra:
  - o próprio saldo;
  - um **agregador** (pai + filhas na mesma moeda), **calculado em tempo de execução** (`AccountAggregator`), não armazenado no banco.
- Ordem na carteira: conta principal primeiro; depois por total, do maior para o menor.
- Tipos de conta são **fixos** e definidos no `ithring_vest_liquibase` (inclui contas de cripto: bitcoin, ethereum, usdc).
- A **reserva de emergência** é a conta do tipo `default_type_account.emergency_reserve` (tipo padrão do liquibase), inclusive quando é subconta. Nunca identifique pelo nome digitado.
- **Não é permitido excluir** uma conta (independente, pai ou filha) que tenha:
  - saldo diferente de zero;
  - subcontas;
  - cartões vinculados.

  O usuário vê uma mensagem com o motivo.
- **Edição:** nome, moeda e conta pai ficam fixos depois da criação (campos desabilitados e fora do `updateJson`).
- **Ativar/desativar** (`is_blocked`), só na edição (seção "Status da conta"):
  - desativar uma conta pai **desativa junto todas as subcontas ativas**, no mesmo `WriteBatch`;
  - não é permitido desativar uma conta quando ela ou uma das subcontas ativas tem **cartão ativo com gasto**
    (`value_spent != 0`);
  - os cartões ativos **sem gasto** (da conta e das subcontas) são **bloqueados automaticamente** no mesmo
    `WriteBatch` (invariante: conta inativa não tem cartão ativo);
  - reativar a conta **não** reativa as subcontas nem desbloqueia os cartões (o usuário reativa cada um).

  O usuário vê uma mensagem com o motivo.
- **Contas inativas** nunca são carregadas junto com as ativas: agregador, patrimônio, reserva e saúde financeira
  usam só as ativas. Na carteira, um filtro na AppBar alterna entre **Contas ativas** e **Contas inativas**
  (as inativas são buscadas sob demanda, numa lista separada).
- Textos de interface definidos para o cadastro (via `flutter_i18n`):
  - campo: "Conta pai (opcional)"
  - placeholder / opção: "Nenhuma — conta independente"
  - texto auxiliar: "Selecione uma conta para criar uma subconta"
- Sem conta pai selecionada → conta independente. Com conta pai → subconta.
- A hierarquia deve continuar compreensível depois do cadastro (identificar a conta superior e o relacionamento).

## 5. Lançamentos e investimentos

- Tela de registro (módulo `releases`, item "Lançamento" da bottom bar) com as abas **Despesa, Receita,
  Transferência e Investimento**.
- Documentos em `releases/{yyyy-MM}/{uid}/{id}`, no **mês local da data do lançamento** (mesma regra das categorias).
  Campos: `type` (`expense`/`revenue`/`transfer`/`investment`/`card_payment`), `description`, `amount` (int ×100, moeda da origem), `date` (ISO
  UTC), `account_id`, `card_id`, `category_id`, `payment_method_id`, `destination_account_id`,
  `destination_amount`, moeda da origem (`coin_*`) e do destino (`destination_coin_*`), `category_amount` (int ×100,
  valor somado na categoria, na moeda dela; 0 na transferência) e moeda da categoria (`category_coin_*`, vazia na
  transferência).
- Efeitos, gravados numa **Transaction** junto com o lançamento:
  - despesa no **crédito**: soma no `value_spent` do cartão e no `amount` da fatura aberta (`invoice_id`, §6.1); a conta
    não muda;
  - demais despesas: subtrai do saldo da conta;
  - receita: soma no saldo da conta;
  - despesa e receita somam o `category_amount` no `value_spent` da **categoria do mês da data** (e recalculam o
    `percentage`); a transaction recusa o lançamento se a moeda da categoria não for a `category_coin_*`;
  - transferência: subtrai da origem e soma o **valor recebido** no destino (sem categoria).
- Saldo negativo e gasto acima do limite do cartão são **permitidos**; o card "Saldo após lançamento" mostra o valor
  com a cor de alerta.
- Regras do formulário: valor > 0 (até o máximo do `CoinFormatter`); descrição obrigatória com até 100 caracteres;
  data hoje, ontem ou escolhida no calendário, **nunca futura** ("Agendar" é em breve); só contas ativas e cartões
  ativos; destino da transferência diferente da origem. Se a categoria não existir no mês da data, o lançamento é
  recusado.
- O seletor mostra as categorias do tipo em **qualquer moeda**; as de outra moeda (comparada pelo código ISO; categoria
  sem moeda = moeda do usuário) aparecem com o código ISO.
  - Na mesma moeda, a categoria recebe o próprio valor do lançamento.
  - Em outra moeda, aparece o campo **"Valor na moeda da categoria"**, **pré-preenchido** com o valor convertido pela
    **cotação do momento** (`QuoteMobx.snapshot`, também para datas passadas; `QuoteConverter`, half-even) e
    **editável** (ex.: para bater com a fatura, que tem IOF e taxa própria). Enquanto o usuário não editar, o campo
    acompanha o valor digitado; trocar a categoria ou a moeda recalcula.
  - Se o par não estiver nas cotações em memória, o formulário busca só esse par (uma vez por formulário), sem guardar
    no `QuoteMobx`; o salvar fica bloqueado durante a busca.
  - **Sem cotação**, o campo fica zerado e o usuário informa o valor (obrigatório, > 0, até o máximo do
    `CoinFormatter`), sem toast.
  - O saldo da conta / gasto do cartão continua na moeda do lançamento.
- **Forma de pagamento** só na despesa, vinda da coleção `payment_methods`; receita e transferência não têm forma de
  pagamento.
- Parcelamento, recorrência e agendamento aparecem como "em breve".
- **Detalhe, edição e exclusão** (toque no lançamento, no dashboard ou na tela "Lançamentos"): só **despesa, receita e
  transferência**. Investimentos (manuais ou de nota importada) e pagamento de fatura só são exibidos.
  - A edição usa o mesmo formulário; o **tipo é fixo**. A exclusão pede confirmação.
  - Uma única **Transaction** lê o lançamento gravado (nunca a cópia em memória), desfaz o efeito antigo e aplica o novo
    em conta, cartão, fatura e categoria (`ReleaseEffects`); se ele não existir mais, a alteração é recusada.
  - Data em outro mês: o documento muda de pasta (mesmo id) e as categorias dos dois meses são ajustadas.
  - **Compra no crédito em fatura fechada ou paga** (ou sem fatura conhecida): só a **descrição e a categoria** mudam; não
    pode ser excluída.
  - **Conta ou cartão inativo:** edição e exclusão bloqueadas, com mensagem pedindo para ativar.
  - O `created_at` é mantido e `updated_at` é gravado; o resumo dos meses passados afetados sai do cache da análise.
- O dashboard mostra os **5 lançamentos mais recentes do mês** ("Últimas transações"). Uma transferência entre
  moedas diferentes (comparadas pelo código ISO) mostra o **valor recebido** no destino e, abaixo, o valor enviado na
  moeda de origem; com os valores ocultos, aparece só o valor mascarado.
- Depois de registrar um lançamento, o app vai para o dashboard.
- **Abertura do formulário:** contas, cartões, categorias do mês e formas de pagamento vêm das stores em memória
  (`AccountMobx`, `CardMobx`, `CategoryMobx`, `PaymentMethodMobx`, via `ReleaseFormDataLoader`); o Firestore só é lido
  para o que ainda não foi carregado, e as categorias são relidas se o mês virou com o app aberto. As formas de
  pagamento são lidas uma vez por sessão (limpas no logout). Se uma store estiver sendo recarregada (ex.: logo depois
  de um lançamento), o formulário espera essa carga em vez de mostrar os saldos antigos.
- **Tela "Lançamentos"** (botão "Ver todos" ao lado de "Últimas transações" no dashboard): todos os lançamentos de um
  mês de orçamento, do mais recente para o mais antigo, **agrupados por dia** (cabeçalho `dd/MM`; o tile mostra o tipo
  no lugar da data).
  - Paginação por **rolagem infinita**, **15 por página** (`ReleaseUseCase.pageSize`); o cursor é o documento do último
    lançamento carregado (`startAfterDocument`), que desempata datas iguais pelo id. Se a próxima página falhar, a lista
    mostra "Tentar novamente" no fim e **não** repete o pedido sozinha.
  - **Seletor de mês** (‹ mês ›): abre no mês corrente; volta livremente; não avança além do mês corrente.
  - Abre com os valores **ocultos se estiverem ocultos no dashboard**, e tem o próprio botão de mostrar/ocultar.
  - É aberta por cima do dashboard (com voltar e sem bottom bar); o toque abre o detalhe, e a lista é recarregada se o
    lançamento foi alterado ou excluído.
- **Aba Investimento** (compra e venda de um ativo já cadastrado; criar o ativo continua na Carteira):
  - o **ativo** é uma conta de investimento ativa (`is_investment_account`), com `amount` = **valor aplicado** (custo,
    moeda do ativo) e `qtd_stock` = quantidade; o dinheiro sai/entra numa **conta comum obrigatória** (nunca outra
    conta de investimento) — "Pagar com" na compra, "Receber em" na venda;
  - campos extras do documento, só no `type: investment` (lidos com cast obrigatório nesse tipo): `operation`
    (`buy`/`sell`), `asset_account_id`, `asset_amount` (int ×100, moeda do ativo), `asset_coin_*` e `quantity`
    (`double`, 0 para ativo sem quantidade); `category_amount` = 0;
  - **compra:** a conta perde `amount`; o ativo ganha `asset_amount` no valor aplicado e `quantity` na quantidade;
  - **venda:** a conta recebe `amount`; o ativo perde `quantity` e o **custo pelo preço médio**
    (`valor aplicado × quantidade vendida ÷ quantidade atual`, `BigInt`, half-even no centavo; vender tudo zera o custo
    exatamente). A diferença entre o valor da venda e o custo é o resultado realizado (ainda não exibido);
  - **ativo sem quantidade** (`has_qtd_stock = false`, ex.: renda fixa): compra soma e resgate subtrai o
    `asset_amount`; o formulário não pede quantidade;
  - quantidade > 0 com até **8 casas** (`QuoteConverter.scale`), aceita `,` ou `.`, somada/subtraída como inteiro
    escalado (sem erro de `double`); venda acima da quantidade (ou do valor aplicado, sem quantidade) é recusada no use
    case **e** de novo dentro da Transaction, com os valores atuais (`InvestmentCalculator`);
  - ativo que controla quantidade, com **quantidade 0 e valor aplicado > 0** (ex.: cadastrado sem a quantidade): a venda é
    recusada (não há preço médio) e a mensagem pede para informar a quantidade na edição do ativo, na Carteira;
  - **moedas diferentes** (conta × ativo, pelo código ISO): campo "Valor na moeda do ativo", com o mesmo
    comportamento do "Valor na moeda da categoria" (cotação do momento, editável, busca avulsa do par, sem cotação o
    usuário informa); a Transaction recusa se a moeda do ativo não for a `asset_coin_*`. O campo é obrigatório também na
    **venda** de ativo com quantidade, mesmo sem mudar a posição: é o valor da venda na moeda do ativo, necessário para o
    futuro resultado realizado;
  - **preço médio** = valor aplicado ÷ quantidade, calculado em tempo de execução (nunca persistido), mostrado na
    prévia do lançamento e nos ativos da Carteira;
  - prévia: saldo da conta após o lançamento + valor aplicado, quantidade e preço médio do ativo após o lançamento;
  - o tile do lançamento mostra "Investimento · Compra/Venda" e, entre moedas, o valor na moeda do ativo abaixo.
- Classes de ativo: ações, FIIs, ETFs, renda fixa, cripto, internacionais e outras definidas no `ithring_vest_liquibase`.
- Transferência entre contas de **moedas diferentes é permitida**. O usuário **informa o valor recebido** no destino
  (a cotação ainda não pré-preenche esse valor).
- Dados exibidos por ativo: ticker/identificação, quantidade, preço médio, preço atual e saldo.
- Conta de investimentos pode ter vários ativos (área expansível). Estado vazio "Ativos (0)" deve ser visualmente distinto.
- Lançamentos recorrentes/parcelados: existirão, regras _(em aberto)_.
- Passivos e bens móveis/imóveis: ficam para a **V2** — não implemente agora.

### 5.1. Importação de notas de corretagem

> Fase 1 do relatório de IR (a fase 2, o relatório para a declaração, usará os dados gravados aqui).

- Aberta por cima da tela atual, por dois caminhos: o card "Importar nota de corretagem" do **dashboard** (entre a
  saúde financeira e o fluxo mensal, visível para todos, mesmo sem investimentos) e o botão da aba Investimento.
- **Formatos:** nota de negociação no padrão **B3/SINACOR** (conferida com notas da Rico e da Nu Invest) e a
  *Transaction Confirmation* da **Avenue** (em USD). Outro formato: "Não foi possível ler esta nota".
- O PDF é lido **só no aparelho** (`pdfrx`): nunca é salvo, enviado nem logado. PDF com senha pede a senha, que não é
  guardada. Um PDF pode ter várias notas (as páginas da mesma nota são agrupadas pelo número): a revisão mostra uma
  por vez, com "Pular esta nota".
- **Mercados:** à vista e fracionário. Opções, exercício de opção, termo e futuro aparecem como "Não suportada" e a
  nota inteira não pode ser importada _(opções, exercício e vencimento ficam para uma próxima entrega)_.
- **Taxas** = valor das operações − IR retido − líquido da nota (o resumo financeiro muda de corretora para
  corretora). São rateadas pelo valor bruto de cada operação (inteiro, half-even, o resto na maior operação): a
  compra soma a taxa ao custo, a venda desconta do valor. Totais que não conferem (taxa negativa) bloqueiam a
  importação.
- O **IR retido** (linhas "I.R.R.F.") fica só no documento da nota; o saldo da conta da corretora muda pelo
  **líquido da nota** (operações, taxas e IR).
- **Ticker:** vem da nota quando ela traz (Avenue: o símbolo; ISIN quando não há símbolo) ou é digitado na revisão.
  O app guarda no aparelho (`flutter_secure_storage`, por uid, apagado no logout e na exclusão da conta) o par nome do
  papel → ticker e sugere nas próximas importações.
- **Ativo:** é usado o ativo existente (conta de investimento ativa, na moeda da nota, cujo `ticker` — ou nome — é o
  ticker); senão é criado um **novo ativo** com nome = ticker, campo `ticker`, moeda da conta da corretora e o tipo
  sugerido pelo ticker (final 3 a 8 = ação, 11 = FII, 32/33/34/35/39 = BDR; nota em outra moeda = internacional),
  editável entre os tipos de investimento que não são cripto. Os novos ativos podem ficar sob uma **conta pai**
  (independente e ativa) ou como contas independentes.
- **Conta da corretora:** conta comum (não de investimento), ativa e na moeda da nota; vem selecionada a principal
  (ou a única opção).
- Dentro da nota, as **compras são aplicadas antes das vendas** (day trade); venda acima da posição é recusada no use
  case e de novo dentro da Transaction.
- **Gravação**, numa única **Transaction** por nota: cria os novos ativos, atualiza a posição dos existentes
  (`InvestmentCalculator`, preço médio), grava um lançamento `investment` por operação em `releases/{yyyy-MM}/{uid}`
  (mês local do pregão, data do pregão ao meio-dia), com `brokerage_note_id` e `is_day_trade`, ajusta o saldo da
  conta da corretora e grava `brokerage_notes/{uid}/{uid}/{id}`.
- **Nota repetida é recusada:** o id é determinístico (SINACOR: CNPJ da corretora + número da nota; Avenue: data e
  operações).
- Até **150 operações** por nota (limite de escritas da Transaction). Nota com data em mês passado apaga o resumo
  daquele mês no cache da análise.
- Documento `brokerage_notes`: `id`, `broker_name`, `number`, `trade_date` (ISO UTC), moeda (`coin_*`, da conta da
  corretora), `settlement_account_id`, `fees_amount`, `irrf_amount`, `net_amount` (int ×100) e `operations` (por
  operação: `release_id`, `asset_account_id`, `ticker`, `security`, `operation`, `market`, `quantity`, `price`,
  `gross_amount`, `fee_amount`, `is_day_trade`) e `created_at`.
- Depois de importar, o app vai para o dashboard; se todas as notas forem puladas, volta à tela de onde a
  importação foi aberta (dashboard ou formulário).

## 6. Cartões e categorias

- Cartão de crédito com fatura, fechamento/vencimento e limite **já existe** neste repositório — reutilize.
- **Pagamento da fatura** (planejado, fora do app): uma Lambda verifica todo dia os cartões que vencem na data e debita
  a fatura da conta vinculada automaticamente. O app não faz esse débito. Veja o contrato na §6.1.
- O **dia de fechamento precisa ser sempre antes do dia de vencimento** (fechamento < vencimento; dias de 1 a 28).
- O cartão é vinculado a uma conta **pai ou independente** (o seletor não exibe as contas filhas) e usa a moeda dela.
  Na edição, um cartão já vinculado a uma conta filha mantém o vínculo (nunca é re-vinculado sem ação do usuário).
- Percentual usado do cartão = gasto ÷ limite, recalculado a cada gravação.
- O campo `percentage` de cartões e categorias é gravado **de propósito** (será usado em funcionalidades futuras),
  na escala ×100 do `CoinFormatter.intToPercentage` (5000 = 50%). Ele **precisa ser recalculado em toda gravação**
  (criação e atualização: `CardEntity.usedPercentage` / `CategoryEntity.usedPercentage`); nunca regrave o valor lido do
  banco. A UI continua exibindo o valor calculado em tempo de execução.
- Bloquear/desbloquear cartão é **controle interno** do app. **Não há integração com bancos.**
- **Não é permitido excluir** um cartão com gasto (`value_spent != 0`); o usuário vê uma mensagem com o motivo.
  A exclusão fica na edição do cartão, com confirmação.
- A edição de conta e de cartão grava **só o que o usuário alterou** (conta) e nunca o `value_spent` (cartão, cujo
  `percentage` é recalculado do gasto gravado no banco), para não desfazer um débito feito pela Lambda.
- O nome do cartão fica fixo depois da criação (campo desabilitado na edição).
- Ao editar um cartão de conta inativa, a conta vinculada é buscada entre as inativas; o cartão **nunca** é
  re-vinculado a outra conta sem ação do usuário.
- **Não é permitido ativar** um cartão vinculado a uma conta inativa (validado no `CardUseCase.updateCard`);
  o usuário vê uma mensagem pedindo para ativar a conta primeiro. O cartão bloqueado continua editável.
- Limite de categoria é **mensal**; **não gera alertas**, mas altera as mensagens da saúde financeira.
- Categorias de gasto: essenciais e não essenciais. Os documentos ficam por mês (`categories/{yyyy-MM}`), usando o mês **local** do usuário.
- **Virada do mês** (planejado, fora do app): uma Lambda verifica e cadastra as categorias do novo mês. O app só lê; não
  copia categorias de um mês para o outro.
- **Planejamento** (item "Planejamento" da bottom bar, módulo `categories`): abas **Categorias** e **Objetivos** (§7.1).
  Abre na aba Categorias; `/categories?tab=goals` abre na aba Objetivos. A busca da AppBar só aparece na aba Categorias.
- **Listagem de categorias** (aba "Categorias" do Planejamento): filtros Todas / Essenciais / Não essenciais / Receitas e
  busca local pelo nome traduzido. O percentual usado (gasto ÷ limite) é **calculado em tempo de execução**
  (`CategoryEntity.usedPercentage`); o campo `percentage` gravado não é exibido, mas é recalculado a cada gravação
  (veja a regra do `percentage` acima). Limite 0 mostra 0%; acima de 100%
  mostra o valor real e a barra fica cheia. O card "Saúde Financeira" abre a edição da estratégia.
- **Criação de categoria** ("Nova categoria" na listagem): uma categoria por vez, numa única tela (diferente do
  onboarding, que cria N de uma vez). Campos: nome, tipo (Receita / Essencial / Não essencial), moeda (padrão: a do
  usuário), limite mensal e ícone.
  - nome com 3 a 50 caracteres e **único no mês**, comparado com o nome exibido (traduzido) das categorias do mês,
    ignorando maiúsculas e espaços nas pontas;
  - limite mensal maior que zero (inclusive receitas, como no onboarding);
  - o ícone é escolhido entre os ícones das `default_categories` (sem repetição); sem ícones disponíveis, a categoria
    fica sem ícone (a UI usa o ícone padrão);
  - a categoria é criada só no mês corrente (`categories/{yyyy-MM}`), sem gasto.
- **Edição de categoria** (toque no card da listagem): só o **limite mensal** pode ser alterado; nome, tipo, moeda e
  ícone ficam fixos depois da criação (a moeda não muda porque já pode haver gasto).
- **Não é permitido excluir** uma categoria com gasto no mês (`value_spent != 0`); o usuário vê uma mensagem com o
  motivo. A exclusão fica na edição da categoria, com confirmação, e remove só o documento do mês corrente.

### 6.1. Fatura do cartão (contrato entre o app e a Lambda)

- Documento `invoices/{uid}/{uid}/{cardId}_{yyyy-MM}` (mês do **vencimento**): `id`, `card_id`, `month_key`,
  `closing_date`, `due_date` (ISO UTC), `amount` (int ×100), moeda (`coin_*`), `status` (`open`/`paid`), `paid_at`,
  `created_at` e `updated_at`.
- "Fechada" não é gravado: vale a partir do dia de fechamento. Compra **no dia do fechamento** já entra na próxima fatura.
- Toda compra no crédito entra na fatura **aberta no momento do registro**, mesmo com data antiga (o total de uma fatura
  fechada nunca muda). O lançamento guarda o `invoice_id`; a fatura é criada na primeira compra.
- O `value_spent` do cartão é a soma das faturas ainda não pagas (limite em uso). Mudar os dias do cartão só vale para as
  faturas ainda não criadas.
- **Lambda, no dia do vencimento, numa única transação** (e só se `status == open`): subtrai o `amount` do saldo da conta
  vinculada (**mesmo sem saldo**, pode ficar negativo), subtrai do `value_spent` do cartão e recalcula o
  `percentage`, marca `paid` e `paid_at` e cria em `releases/{yyyy-MM}/{uid}/{id da fatura}` um lançamento
  `type: card_payment` com os mesmos campos obrigatórios da despesa (`account_id` = conta debitada, `card_id`,
  `invoice_id`; `category_id` e `payment_method_id` vazios; `category_amount` 0). O id fixo impede o débito em dobro.
- O app mostra o `card_payment` como "Pagamento de fatura", sem categoria, fora da análise e sem edição (as compras já
  contaram nas categorias).

## 7. Saúde financeira

> **Especificação:** `docs/financial-health-engine.md` (5 pilares, 14 indicadores, pesos, faixas e histórico
> versionado). As decisões da matriz v1 e as pendências estão na seção 15 do guia.

- Pontuação **0–100** em **4 níveis**: 0–49 Ruim, 50–69 Mediano, 70–89 Bom, 90–100 Muito bom.
- 5 pilares (pesos 25/25/20/20/10): Segurança Financeira, Controle Financeiro, Saúde do Crédito, Construção Patrimonial
  e Planejamento Financeiro. Cada indicador tem um status (`calculated`, `insufficient_data`, `not_applicable`,
  `error`); **falta de dado nunca vira nota zero**.
- Cálculo **no app** (`FinancialHealthCalculator`, matriz em `FinancialHealthMatrix`), exposto como `@computed
  evaluation` no `FinancialHealthMobx`, sempre que os dados do usuário mudam. Os indicadores de período usam os
  **meses completos** (o mês corrente não entra), lidos do resumo mensal da análise (6 meses completos no cache).
- **Avaliação incompleta:** com algum pilar sem dados, a nota exibida considera só os pilares com nota e a tela mostra
  "Avaliação incompleta" com a confiabilidade (% da matriz que pôde ser avaliada).
- Dívidas (passivos) são V2: os indicadores de dívidas ficam sem dados. Sem cartão ativo, a utilização do crédito
  não se aplica.
- **Histórico:** a avaliação do mês corrente é gravada em `financial_health/{uid}/{uid}/{yyyy-MM}` (um documento por
  mês, sobrescrito só quando a avaliação muda); meses passados **nunca** são recalculados, nem quando a matriz muda.
  Cada registro guarda a `matrix_version` e o patrimônio do mês (usado na evolução patrimonial). É a única forma
  persistida da pontuação.
- Comunicação: motivacional, construtiva e acessível; nunca julgadora ou constrangedora; foco em oportunidades de
  melhoria. Textos (níveis, pilares, indicadores, pontos positivos, pontos a melhorar e dicas) só como chaves i18n.

### Tela de saúde financeira (módulo `financial_health`)

- Aberta pelo card "Saúde financeira" (dashboard, análise e categorias), por cima da tela atual (com voltar e sem
  bottom bar).
- Mostra a nota com o nível e a mensagem, os 5 pilares (nota, barra e frase por faixa; "—" quando sem dados), a "Dica
  do IthringVest" (a recomendação mais relevante; "Ver dicas" lista todas), os destaques e pontos de atenção e "Seu
  progresso" (nota dos últimos 6 meses gravados; a linha aparece a partir do 2º mês).
- Tocar num pilar abre os indicadores (nota ou status, resultado medido e o que cada um avalia); o pilar Planejamento
  leva à aba Objetivos do Planejamento (com `go`, por ser aba da bottom bar). O (i) da AppBar explica a pontuação, os pesos e a versão da matriz.
- Pull-to-refresh recarrega os dados do usuário.

### 7.1. Objetivos financeiros (aba "Objetivos" do Planejamento, módulo `categories`)

- Documentos em `goals/{uid}/{uid}/{id}`: `name`, `target_amount` (int ×100), `account_id`, `deadline` (ISO UTC,
  opcional), `importance` (`high`/`medium`/`low`), `monthly_contribution` (int ×100, 0 = sem meta de aporte), moeda
  (`coin_*`, copiada da conta vinculada) e `created_at`/`updated_at`.
- O **valor acumulado** é o valor da conta vinculada (com as subcontas, se for conta pai), calculado em tempo de
  execução e convertido para a moeda do objetivo pela cotação; sem cotação (ou conta inativa), aparece como
  indisponível e o objetivo fica fora da pontuação. Nunca é persistido.
- Regras do formulário: nome com 3 a 50 caracteres; valor-alvo > 0 (até o máximo do `CoinFormatter`); aporte mensal
  ≥ 0; conta ativa obrigatória; prazo opcional, sempre futuro. A conta (e a moeda) fica fixa depois da criação.
- Lista na aba Objetivos do Planejamento (também aberta pelo "Gerenciar objetivos" do pilar Planejamento); criar
  pelo botão "Novo objetivo", editar/excluir (com confirmação) tocando no objetivo; o formulário abre empilhado. Objetivos são carregados uma vez por sessão (`GoalMobx`) e limpos no logout.

### Tela de análise (módulo `analysis`, item "Análise" da bottom bar)

- Mostra o card do score (abre a tela de saúde financeira), a distribuição do mês, um banner da estratégia, o card "Sua estratégia atual" e a evolução mensal.
- Os gráficos mostram **o que foi lançado** (`value_spent` das categorias do mês e os lançamentos de investimento do
  mês, na moeda do usuário), não o planejado: podem divergir da estratégia do usuário (`financial_balance`, ex.: 50/30/20).
- Grupos: **Essenciais**, **Não essenciais**, **Investimentos** e **Sobra**.
  - Investimentos = compras − vendas do mês (pelo `amount`, na moeda da conta, convertido para a moeda do usuário),
    nunca negativo. Mês corrente: lidos a cada abertura da tela (consulta `type == investment` no mês) e convertidos
    pela cotação do momento; meses passados: junto com o resumo do cache, pela cotação de fechamento. Sem cotação, o
    investimento fica de fora e o card avisa (como as categorias).
  - Sobra = receita − (essenciais + não essenciais + investimentos), nunca negativa.
  - A saúde financeira usa os investimentos dos meses completos na taxa de investimento (veja a seção 7).
- Percentuais = **% da receita do mês**, com aritmética inteira na escala ×100 do `CoinFormatter.intToPercentage`
  (`SpendingDistribution`). Sem receita, os valores aparecem sem percentual.
- Card "Sua estratégia atual": cada grupo mostra o percentual planejado e o **realizado sobre o planejado do mês**
  ("R$ 800,00 de R$ 1.000,00"; planejado = receita do mês × percentual). Sem receita no mês, só o realizado. O banner
  continua comparando só os gastos.
- **Falha só nos investimentos do mês corrente:** na primeira carga, a tela abre com um aviso e "Tentar novamente" (que
  recarrega só a análise). Os investimentos são desconhecidos, não zero: a distribuição junta "Sobra e investimentos", o
  card da estratégia mostra "Indisponível" e a evolução fica com lacuna nessas duas linhas. Com dados já na tela, eles são
  mantidos e a falha vira um toast. A falha dos meses passados continua mostrando o erro da tela.
- Banner (a primeira regra que se aplicar), comparando em **pontos percentuais inteiros** (truncados):
  1. sem receita → mensagem neutra;
  2. essenciais acima da meta → alerta com a diferença;
  3. não essenciais acima da meta → alerta com a diferença;
  4. senão "Dentro da sua estratégia", com a margem até o limite de essenciais.
- Distribuição: seletor com os meses da janela. Evolução mensal: janela **fixa de 6 meses** (mês corrente + 5
  anteriores); mês sem receita fica como lacuna nas linhas.
- "Ver detalhes" do score abre a tela de saúde financeira; o sino de notificações é "em breve". "Editar estratégia" abre a edição da estratégia (abaixo).
- **Edição da estratégia** (`financial_balance`; aberta pelo "Editar estratégia" da análise e pelo card "Saúde
  Financeira" da listagem de categorias):
  - um slider por grupo (Essenciais, Não essenciais, Investimentos), de **0% a 100%**, de **5 em 5** pontos;
  - "Usar modelo recomendado (50/30/20)" aplica o modelo padrão (a estrela fica cheia enquanto a estratégia for ele);
  - o "Salvar" só fica habilitado quando os três grupos **somam 100%** (o total fica com a cor de alerta e uma
    mensagem); o `UserUseCase.updateFinancialBalance` recusa de novo a estratégia inválida;
  - a prévia mostra o percentual de cada grupo e, com receita no mês corrente, o valor de cada um (receita do mês na
    moeda do usuário × percentual); sem receita, só os percentuais;
  - grava só `financial_balance` e `updated_at` em `users/{uid}`; a pontuação e a análise são recalculadas no app.
- **Cache local dos meses passados** (`MonthlySummaryLocalDataSource`, `flutter_secure_storage`, vinculado ao uid):
  - guarda só os totais de cada mês (receita, essenciais, não essenciais, investimentos, quantidade de categorias, de
    categorias com limite e dentro do limite, se houve lançamento no mês e o `coin_acronym`) dos **6 meses completos**
    (a análise mostra os 5 últimos; a saúde financeira usa os 6); cada mês passado é lido do Firestore uma vez (ex.: na virada do mês) — evita reler as categorias de 6 meses a cada abertura;
    o cache tem versão (`schemaVersion`, aumentada a cada mudança do resumo): um cache de outra versão (ex.: gravado
    antes do campo `investments`) é descartado sem registrar erro no Crashlytics e os meses são relidos;
  - o mês corrente **nunca** é cacheado (vem do `CategoryMobx`); se o mês virou com o app aberto, as categorias são
    recarregadas ao abrir a tela;
  - invalidação: um lançamento de despesa, receita ou investimento com data em mês passado apaga o resumo daquele mês (antes de
    gravar o lançamento); resumo em outra moeda é ignorado;
  - o pull-to-refresh **não** apaga o cache;
  - o cache é apagado no logout (inclusive o automático de quem não marcou "lembrar de mim");
  - risco aceito: um lançamento com data passada feito em **outro aparelho** não invalida o cache deste.
- **Categorias em outras moedas:**
  - mês corrente: convertidas pela cotação do momento (nota "Cotação atual: 1 USD = R$ x" no card de distribuição);
  - meses passados: convertidas pela **cotação de fechamento do mês** (último `bid` da AwesomeAPI entre o 1º e o
    último dia do mês, invertido quando só o par contrário existe), guardada junto com o resumo no cache
    (`exchange_rates`) e mostrada no card
    ("Cotação de fechamento (dd/MM): ...");
  - sem cotação para um par, a categoria fica de fora e o card avisa ("Valores em moedas sem cotação não foram
    incluídos"); se a **busca** da cotação de fechamento falhar, o resumo daquele mês **não** é gravado no cache (é
    buscado de novo na próxima abertura); se a AwesomeAPI só não tiver o par, o resumo parcial é gravado.

## 8. Autenticação e sessão

- Login por e-mail/senha (`firebase_auth`). Login com Google ainda **não existe** (botão oculto; exige o pacote `google_sign_in`).
- "Esqueci minha senha" envia o e-mail de redefinição do Firebase, sem revelar se o e-mail está cadastrado.
- E-mail com no máximo **254 caracteres** (RFC 5321); acima disso o usuário vê a mensagem de tamanho, antes da validação de formato.
- "Lembrar de mim":
  - guarda **só o e-mail** no `flutter_secure_storage` — a senha **nunca** é armazenada;
  - a sessão é a do Firebase Auth; com "lembrar de mim" desmarcado, o app faz logout ao abrir de novo.
- Logout limpa todos os dados do usuário em memória (stores MobX e `Session.user`). Fica **só nas configurações**
  ("Desconectar conta", §8.1); o dashboard não tem botão de logout.
- Cadastro em etapas (`step_missing`): `categories` → `categoriesSelected` → `accounts` → `creditCard` → concluído. Cada etapa grava o dado e o avanço da etapa no mesmo `WriteBatch`. Pular o cartão conclui o cadastro.
- Rotas protegidas por `redirect` central no `go_router`: sem usuário → apresentação; cadastro incompleto → cadastro.
- As telas da bottom bar (Início, Análise, Lançamento, Carteira e Planejamento) são **abas**: abertas com `go`, sem botão de voltar
  na AppBar, e o voltar do sistema pede confirmação para sair do app (`showExitAppDialog`).
- Nenhum dado pessoal sai para serviços de terceiros (ex.: avatar é gerado localmente com as iniciais).

### 8.1. Configurações (módulo `settings`)

- Aberta ao tocar no **nome do usuário** na AppBar do dashboard, por cima dele (com voltar e sem bottom bar).
- Mostra o perfil (avatar com as iniciais, nome, e-mail e "Membro desde", pelo `created_at` de `users/{uid}`) e as
  seções, nesta ordem: **Preferências**, **Suporte e ajuda** e **Sobre o aplicativo**; no fim, "Excluir minha conta"
  e "Desconectar conta". Foto com câmera e selo de plano (do mockup) não existem.
- **Preferências → Moeda principal:** lista as moedas da coleção `coins`; escolher outra pede confirmação.
  - Grava **só** os `coin_*` (`coin_acronym`, `coin_symbol`, separadores e `decimal_places`) e `updated_at` em
    `users/{uid}` (`UserUseCase.updateMainCoin`, que recusa a moeda atual, comparada pelo código ISO).
  - Contas, cartões e categorias **continuam na moeda deles**; patrimônio, análise, saúde financeira e objetivos
    passam a ser exibidos na nova moeda, convertidos pela cotação (sem cotação, valem as regras da §3).
  - Depois de salvar, os dados do usuário são recarregados (`loadUserData(forceRefresh: true)`): cotações dos pares
    da nova moeda, resumos dos meses passados (o cache em outra moeda é ignorado e relido) e a avaliação do mês
    corrente, gravada no histórico com a nova moeda. Registros antigos do histórico guardam a própria
    `coin_acronym` e não entram na evolução patrimonial de outra moeda.
  - Novas contas e categorias passam a sugerir a nova moeda.
- **Suporte e ajuda** (Central de ajuda, Entre em contato, Enviar feedback, Reportar problema) e **Sobre o
  aplicativo** (Política de privacidade, Termos de uso) aparecem como "Em breve", sem ação. "Versão
  atual" mostra a versão instalada (`package_info_plus`, via `AppInfo`).
- **Novidades** (Sobre o aplicativo): uma tela, aberta por cima das configurações, com um card por versão (da mais
  nova para a mais antiga) e a versão instalada destacada ("Sua versão").
  - Os textos vêm de `assets/release_notes/{idioma}.json` (`pt.json` e `en.json`; outro idioma usa o inglês),
    empacotados com o app: sem rede, sem Firebase. Cada versão tem `version` e `items` (`type`: `new`, `improvement`
    ou `fix`; `text`).
  - Linguagem simples e sem detalhes técnicos. Toda mudança que o usuário perceba entra nos **dois** arquivos, na
    versão do `pubspec.yaml` (um teste falha se a versão do `pubspec.yaml` não tiver notas ou se os idiomas
    divergirem nas versões ou nos tipos).
- **Excluir minha conta:** pede a senha atual (o Firebase Auth só exclui com login recente) e:
  1. reautentica com e-mail e senha (senha errada → "Senha incorreta.", nada muda);
  2. **anonimiza** `users/{uid}`: `name`, `email` e `photo_url` vazios, `is_deleted: true` e `deleted_at`;
  3. apaga o usuário do Firebase Auth;
  4. limpa o cache local da análise, o "lembrar de mim" e as stores, e volta à apresentação.

  Os demais documentos (contas, cartões, categorias, lançamentos, objetivos e histórico) **continuam** sob o uid,
  que deixa de estar ligado a uma identidade. Se o passo 3 falhar, o documento já está anonimizado: num novo login,
  o app tenta excluir o usuário do Auth de novo, faz logout e nunca abre a sessão de uma conta com `is_deleted`.
  **Risco aceito:** textos digitados pelo usuário (ex.: nome de conta "Conta do João", descrições de lançamentos)
  continuam nos documentos.

## 9. Infraestrutura

- **Não há API própria nem Cloud Functions:** as ações do usuário e os cálculos rodam no app. As rotinas agendadas ficarão
  em **Lambdas** (planejadas, fora deste repositório): categorias na virada do mês e débito da fatura do cartão (§6).
- Firestore Rules existem para controle de acesso, mas ficam **só no console do Firebase** (não há arquivo no repositório). Regra sugerida para a exclusão de conta: permitir `delete` em `accounts/{uid}/{uid}/{id}` só quando `resource.data.amount == 0` (subcontas e cartões são validados só no app). Para a exclusão de cartão: permitir `delete` em `cards/{uid}/{uid}/{id}` só quando `resource.data.value_spent == 0`. Para a exclusão de categoria: permitir `delete` em `categories/{month}/{uid}/{id}` só quando `resource.data.value_spent == 0` (o nome único no mês é validado só no app). As regras de desativação de conta (desativação das subcontas, cartão com gasto) são validadas só no app. Para os lançamentos: `releases/{month}/{uid}/{id}` com `read` e `create` só para o próprio usuário, e `update`/`delete` só quando o tipo gravado é `expense`, `revenue` ou `transfer` (`type` e `created_at` fixos; `card_payment` nunca é escrito pelo app); para as faturas, `invoices/{uid}/{uid}/{id}` com `read`, `create` (só `open`) e `update` do `amount` enquanto não estiver paga, sem `delete`; as validações de valor e de saldo ficam no app; se as regras de `releases` validarem a lista de campos, `category_amount`, `category_coin_*` e, nos investimentos, `operation`, `asset_account_id`, `asset_amount`, `asset_coin_*` e `quantity` precisam entrar (e `type` aceita `investment`). O lançamento de investimento atualiza `amount`, `qtd_stock` e `updated_at` da conta do ativo: se as regras de `accounts` limitarem os campos do `update`, `qtd_stock` precisa entrar. Contas de cripto gravam `crypto_ticker` (string, opcional, só no `create`): se as regras de `accounts` validarem a lista de campos, ele precisa entrar. Para a estratégia: o `update` de `users/{uid}` grava `financial_balance` (três números de 0 a 100 que somam 100) e `updated_at`; se as regras de `users` limitarem os campos ou validarem os valores, isso precisa entrar. Para os objetivos: `goals/{uid}/{uid}/{id}` com `read`, `create`, `update` e `delete` só para o próprio usuário (`target_amount` int > 0, `monthly_contribution` int ≥ 0, `importance` em `high`/`medium`/`low`, `name` string de 3 a 50 caracteres). Para o histórico da saúde financeira: `financial_health/{uid}/{uid}/{month}` com `read`, `create` e `update` só para o próprio usuário e **sem** `delete` (`matrix_version` int, `score` nulo ou int de 0 a 100, `data_confidence` int de 0 a 100). Para as configurações: o `update` de `users/{uid}` grava a moeda principal
(`coin_acronym`, `coin_symbol`, `thousand_separator`, `decimal_separator`, `decimal_places` e `updated_at`) e, na
exclusão da conta, `name`, `email` e `photo_url` vazios, `is_deleted == true`, `deleted_at` e `updated_at`; se as
regras de `users` limitarem os campos, isso precisa entrar. Sugestão: negar qualquer `update` em `users/{uid}`
quando `resource.data.is_deleted == true`.
- Regras sugeridas para a importação de notas de corretagem: `brokerage_notes/{uid}/{uid}/{id}` com `read` e `create` só
  para o próprio usuário, **sem** `update` e **sem** `delete`; se as regras de `releases` validarem a lista de campos,
  `brokerage_note_id` e `is_day_trade` precisam entrar; se as de `accounts` validarem a lista de campos do `create`,
  `ticker` (string, opcional) precisa entrar.
- Ícones de contas e categorias vêm do Firestore (código do ícone): o build de release precisa de `--no-tree-shake-icons`.
- O `pdfrx` (leitura das notas de corretagem) compila código nativo no build e baixa o PDFium: o build e os testes
  precisam de um compilador C (no Windows, Visual Studio Build Tools com "Desenvolvimento para desktop com C++").
- **iOS:** versão mínima **15.0** (exigida pelo SDK do Firebase). App Check com **App Attest** em release e o
  provider de debug em builds de debug (o token aparece no console do Xcode e é registrado no Firebase). O app roda só
  em retrato (iPad em tela cheia, sem multitarefa).
- `flutter_masked_text2` e todos os pacotes atuais do `pubspec.yaml` continuam na stack.
- Conexão (app online-only): **bluetooth sozinho conta como sem internet**; junto com wifi, dados móveis ou outra conexão, é ignorado.

## 10. Estado atual

- Coleção padrão `payment_methods` é usada pela forma de pagamento das despesas (só leitura no app).
- Nenhum módulo está pronto de fato. Módulos existentes: `auth`, `dashboard`, `wallet`, `categories` (listagem, criação, edição do limite e exclusão), `releases` (registro de despesa, receita, transferência e investimento; edição e exclusão, exceto investimentos; faturas dos cartões; tela "Lançamentos" com a lista paginada do mês; importação de notas de corretagem B3/SINACOR e Avenue), `analysis` (score, distribuição do mês com investimentos, estratégia e evolução de 6 meses), `financial_health` (tela de saúde financeira, matriz v1), `settings` (perfil, moeda principal, novidades, exclusão da conta e
logout; suporte, política de privacidade e termos de uso em breve); os objetivos financeiros ficam no módulo `categories` (aba Objetivos do Planejamento).
- Ainda não implementados: relatório de IR para a declaração, opções/exercício/vencimento na importação de notas, edição/exclusão de investimentos e de notas importadas, parcelamento, recorrência, agendamento, cotação de ativos da B3 (ações/FIIs/ETFs), taxa sugerida na transferência entre moedas, login com Google, OneSignal e passivos/dívidas (V2; os indicadores de dívidas da saúde financeira ficam sem dados).
- Testes: meta de **100% de cobertura** de linhas em `lib/` (exceto arquivos gerados, `firebase_options.dart` e `main.dart`), com testes unitários, de widget, golden (light e dark) e de integração (`integration_test/`, UseCases mockados). Pacotes: `mocktail`, `bloc_test`, `fake_cloud_firestore`, `firebase_auth_mocks`, `firebase_core_platform_interface` e `integration_test`.
- Fluxo de branches: a branch padrão é a `dev`; cada desenvolvimento é feito numa branch nova a partir dela, com PR para a `dev`. A `master` recebe só os merges de release.
- Pontos que ainda violam as regras (não propagar):
  - `FieldsValidationUtils` traduz mensagens usando `Session.globalContext`.

## 11. Referências visuais

Mockups (tema escuro) em `docs/mockups/`:
`login_dark.png`, `dashboard_dark.png`, `carteira_dark.png`, `lançamentos_dark.png`, `categories.png`, `analysis.png`.
Ao gerar telas, siga a seção 9 do `AGENTS.md`.
