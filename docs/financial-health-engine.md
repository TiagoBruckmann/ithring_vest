# IthringVest — Financial Health
## Guia de implementação — Financial Health Engine

**Versão:** 1.0
**Status:** Especificação funcional
**Módulo:** Financial Health

> **Leitura obrigatória** antes de criar ou alterar qualquer código de pontuação de saúde financeira
> (motor de cálculo, pilares, indicadores, classificação, recomendações, histórico ou telas de score).
> Este guia é a especificação-alvo do score. A seção **0** traduz o guia para a arquitetura real do
> projeto e a seção **15** lista as decisões da matriz v1 (que prevalecem) e as pendências: pendências **não têm regra** — pergunte.

---

# 0. Aplicação no IthringVest

O guia foi escrito de forma genérica. No IthringVest, ele é aplicado com as adaptações abaixo, que
**prevalecem** sobre o texto original das seções seguintes:

| Guia original | No IthringVest |
|---|---|
| Provider | Estado global em **MobX** (`core/domain/source/local/mobx`), estado de tela em **Cubit** (`AGENTS.md`, `copilot-instructions.md` §5). |
| `presentation/widgets/` | Widgets compartilhados em `lib/design_system/widgets`; widgets da feature em `lib/modules/<feature>/app/widgets`. |
| Camadas `Domain` / `Data` / `Presentation` | Domínio em `lib/core/domain` (entities, enums, usecases), dados em `lib/core/data` (datasource, model, repositories), tela em `lib/modules/<feature>/app`. Fluxo `app → usecase → repo → data_source`. |
| `FinancialHealthRepository` / `CalculateFinancialHealthUseCase` | Nomes no padrão do projeto: `<entity>_repo.dart` (`XRepo` + `XRepoImpl`), `<entity>_use_case.dart`, `<entity>_entity.dart`, `<entity>_model.dart`, `<entity>_data_source.dart`. O cálculo puro fica numa classe de domínio testável (como `AccountAggregator` e `FinancialHealthUseCase`). |
| Retorno de erros | `Either<Failure, T>` (`fpdart`) nos UseCases e Repos. |
| "precisão decimal" | Dinheiro sempre em `int` (×100, `CoinFormatter`); somas e razões de valores monetários com aritmética inteira / `BigInt`; conversão de moeda só pelo `QuoteSnapshot.convert` / `QuoteConverter`. Notas (0–100) podem ser `double` internamente, arredondadas de forma consistente num único ponto. |
| "Moedas diferentes" | Converter para a moeda padrão do usuário (`users.coin_acronym`) pela cotação; **sem cotação, o valor não é somado** e o indicador é marcado como parcial (regra de `product-context.md` §3). |
| Textos (classificações, mensagens, recomendações) | Chaves `flutter_i18n` em `pt.json` **e** `en.json`; o domínio devolve só chaves/ids, nunca texto. Linguagem motivacional e não julgadora. |
| Persistência do histórico | Mudança de esquema do Firestore: exige regra no console (Security Rules) e, depois do lançamento, migration no `ithring_vest_liquibase`. |
| Testes | Além dos unitários da seção 11: widget, golden (light e dark) e integração, com 100% de cobertura (`testing.instructions.md`). |

---

# 1. Objetivo do módulo

O módulo Financial Health é responsável por avaliar a saúde financeira do usuário com base em informações financeiras registradas no IthringVest.

O sistema deverá calcular uma pontuação de 0 a 100, considerando cinco pilares:

1. Segurança Financeira.
2. Controle Financeiro.
3. Saúde do Crédito.
4. Construção Patrimonial.
5. Planejamento Financeiro.

Além da pontuação geral, o sistema deverá fornecer:

- Pontuação individual de cada pilar.
- Pontuação individual de cada indicador.
- Classificação da saúde financeira.
- Pontos positivos identificados.
- Pontos que precisam de melhoria.
- Recomendações personalizadas.
- Histórico de evolução da saúde financeira.
- Indicador de confiabilidade da avaliação.

**Regra fundamental:** a avaliação deve ser baseada exclusivamente nos dados financeiros disponíveis no IthringVest. Nunca inventar informações ou assumir que ausência de dados representa uma situação financeira negativa.

# 2. Regras gerais

## 2.1. Escala de pontuação

Todos os indicadores devem retornar valores entre 0 e 100.

- 0 representa o pior resultado possível.
- 100 representa o melhor resultado possível.

## 2.2. Pontuação dos pilares

Cada pilar possui indicadores internos com pesos específicos.

A fórmula geral é:

```
PillarScore = SUM(IndicatorScore * IndicatorWeight) / SUM(IndicatorWeight)
```

Os pesos internos devem ser normalizados quando algum indicador for considerado não aplicável.

Indicadores pendentes por falta de dados não devem ser considerados como zero.

## 2.3. Pontuação geral

A pontuação geral é calculada utilizando os pesos dos cinco pilares.

```
FinancialHealthScore =
    Segurança Financeira    × 0.25
  + Controle Financeiro     × 0.25
  + Saúde do Crédito        × 0.20
  + Construção Patrimonial  × 0.20
  + Planejamento Financeiro × 0.10
```

A pontuação final deve ser arredondada para o inteiro mais próximo.

**Importante:** se algum pilar estiver pendente, a avaliação geral deverá ser identificada como incompleta. Não redistribuir automaticamente o peso de um pilar inteiro sem uma regra de produto explicitamente definida.

# 3. Classificação da saúde financeira

A pontuação geral deverá ser classificada conforme as seguintes faixas:

| Pontuação | Classificação |
|---|---|
| 0–49 | Ruim |
| 50–69 | Mediano |
| 70–89 | Bom |
| 90–100 | Muito bom |

Mensagens sugeridas:

- **Ruim:** "É hora de revisar seus hábitos e buscar ajuda para melhorar sua organização financeira."
- **Mediano:** "Você está no caminho, mas ainda pode melhorar alguns aspectos da sua vida financeira."
- **Bom:** "Sua saúde financeira está em boa forma. Continue evoluindo!"
- **Muito bom:** "Continue assim para conquistar ainda mais liberdade financeira!"

# 4. Estrutura dos pilares

## 4.1. Segurança Financeira — 25%

Objetivo: avaliar a capacidade do usuário de manter sua estabilidade financeira diante de imprevistos.

| Indicador | Peso |
|---|---:|
| Reserva de emergência | 40% |
| Cobertura da reserva (meses) | 35% |
| Estabilidade da renda | 25% |

### 4.1.1. Reserva de emergência

Avalia o progresso da reserva de emergência em relação à meta estabelecida.

```
MetaReserva     = GastosEssenciaisMensais * 6
ReservaProgress = (ReservaAtual / MetaReserva) * 100
```

- Limitar o resultado máximo a 100.
- Considerar somente ativos com liquidez adequada para emergências.
- Não considerar ativos de difícil liquidação como reserva imediatamente disponível.

### 4.1.2. Cobertura da reserva

Avalia quantos meses o usuário conseguiria manter suas despesas essenciais utilizando a reserva disponível.

```
CoverageMonths = ReservaDisponível / GastosEssenciaisMensais
```

| Cobertura | Nota |
|---|---:|
| 0 meses | 0 |
| 1 mês | 20 |
| 2 meses | 40 |
| 3 meses | 60 |
| 4 meses | 75 |
| 5 meses | 90 |
| 6 meses ou mais | 100 |

Para valores intermediários, utilizar interpolação linear.

### 4.1.3. Estabilidade da renda

Avalia a previsibilidade da renda mensal utilizando os últimos seis meses completos.

```
CV = (DesvioPadrão(RendaMensal) / Média(RendaMensal)) * 100
```

| CV | Nota |
|---|---:|
| Até 5% | 100 |
| 5% a 10% | 90 |
| 10% a 15% | 80 |
| 15% a 20% | 70 |
| 20% a 30% | 55 |
| 30% a 40% | 35 |
| 40% a 50% | 20 |
| Acima de 50% | 0 |

Renda variável não deve ser interpretada como necessariamente ruim.

## 4.2. Controle Financeiro — 25%

Objetivo: avaliar o equilíbrio financeiro e a capacidade de controlar os gastos.

| Indicador | Peso |
|---|---:|
| Gastos x receita | 40% |
| Cumprimento do orçamento | 35% |
| Taxa de poupança | 25% |

### 4.2.1. Gastos x receita

```
ExpenseRatio = (DespesasTotais / ReceitaLiquida) * 100
```

Utilizar a média dos últimos três meses completos.

| Comprometimento | Nota |
|---|---:|
| Até 50% | 100 |
| 50% a 60% | 90 |
| 60% a 70% | 75 |
| 70% a 80% | 55 |
| 80% a 90% | 30 |
| 90% a 100% | 10 |
| Acima de 100% | 0 |

Transferências entre contas próprias não devem ser contabilizadas como despesas.

### 4.2.2. Cumprimento do orçamento

Avalia a quantidade de categorias que respeitaram seus limites financeiros.

```
BudgetCompliance = (CategoriasDentroDoLimite / CategoriasComLimite) * 100
```

| Cumprimento | Nota |
|---|---:|
| 100% | 100 |
| 90% a 99% | 90 |
| 80% a 89% | 80 |
| 70% a 79% | 65 |
| 60% a 69% | 50 |
| 40% a 59% | 30 |
| 20% a 39% | 15 |
| Abaixo de 20% | 0 |

Considerar categorias com orçamento configurado e movimentação no período.

### 4.2.3. Taxa de poupança

```
SavingsRate = ((ReceitaLiquida - DespesasTotais) / ReceitaLiquida) * 100
```

| Taxa | Nota |
|---|---:|
| 20% ou mais | 100 |
| 15% a 19,99% | 90 |
| 10% a 14,99% | 75 |
| 5% a 9,99% | 50 |
| 1% a 4,99% | 25 |
| 0% | 10 |
| Negativa | 0 |

## 4.3. Saúde do Crédito — 20%

Objetivo: avaliar o comprometimento financeiro com dívidas e o uso responsável do crédito.

| Indicador | Peso |
|---|---:|
| Comprometimento da renda com dívidas | 40% |
| Utilização do limite de crédito | 25% |
| Dívidas de alto custo | 35% |

### 4.3.1. Comprometimento da renda com dívidas

```
DebtRatio = (ParcelasMensaisDeDividas / ReceitaLiquida) * 100
```

| Comprometimento | Nota |
|---|---:|
| Até 10% | 100 |
| 10% a 20% | 90 |
| 20% a 30% | 75 |
| 30% a 40% | 55 |
| 40% a 50% | 30 |
| 50% a 60% | 15 |
| Acima de 60% | 0 |

Considerar financiamentos, empréstimos, consignados e parcelamentos de dívidas.

Não contabilizar novamente compras comuns de cartão já consideradas nas despesas.

### 4.3.2. Utilização do limite de crédito

```
CreditUtilization = (LimiteUtilizado / LimiteTotal) * 100
```

| Utilização | Nota |
|---|---:|
| Até 10% | 100 |
| 10% a 20% | 95 |
| 20% a 30% | 85 |
| 30% a 40% | 70 |
| 40% a 50% | 55 |
| 50% a 60% | 40 |
| 60% a 70% | 25 |
| 70% a 80% | 15 |
| 80% a 90% | 5 |
| Acima de 90% | 0 |

Usuários sem cartão de crédito devem ter esse indicador marcado como não aplicável.

### 4.3.3. Dívidas de alto custo

```
HighCostDebtRatio = (SaldoDeDividasDeAltoCusto / SaldoTotalDeDividas) * 100
```

| Proporção | Nota |
|---|---:|
| 0% | 100 |
| Até 5% | 90 |
| 5% a 10% | 75 |
| 10% a 20% | 55 |
| 20% a 30% | 35 |
| 30% a 50% | 15 |
| Acima de 50% | 0 |

Usuários sem dívidas recebem 100 pontos nesse indicador.

Considerar especialmente rotativo do cartão, cheque especial e empréstimos com juros elevados.

## 4.4. Construção Patrimonial — 20%

Objetivo: avaliar o crescimento do patrimônio e a capacidade de construir riqueza.

| Indicador | Peso |
|---|---:|
| Evolução patrimonial | 40% |
| Taxa de investimento | 35% |
| Diversificação dos ativos | 25% |

### 4.4.1. Evolução patrimonial

```
NetWorth = TotalAssets - TotalLiabilities
```

A avaliação deve comparar o patrimônio líquido atual com o patrimônio líquido de seis meses atrás.

O cálculo deve considerar aportes, retiradas, valorização e desvalorização dos ativos.

Não premiar exclusivamente o aumento patrimonial decorrente de novos aportes. Preferencialmente, utilizar evolução ajustada pelos fluxos externos de capital.

| Evolução em 6 meses | Nota |
|---|---:|
| 15% ou mais | 100 |
| 10% a 14,99% | 90 |
| 5% a 9,99% | 80 |
| 2% a 4,99% | 65 |
| 0% a 1,99% | 50 |
| -1% a -5% | 30 |
| -5% a -10% | 15 |
| Abaixo de -10% | 0 |

Quando o patrimônio anterior for zero ou negativo, não utilizar divisão percentual convencional. Criar uma regra alternativa baseada na evolução absoluta e na renda do período _(regra em aberto — veja a seção 15)_.

### 4.4.2. Taxa de investimento

```
InvestmentRate = (AportesMensais / ReceitaLiquida) * 100
```

| Taxa | Nota |
|---|---:|
| 20% ou mais | 100 |
| 15% a 19,99% | 90 |
| 10% a 14,99% | 75 |
| 5% a 9,99% | 50 |
| 1% a 4,99% | 25 |
| 0% | 0 |

Considerar aportes efetivos em renda fixa, ações, FIIs, ETFs, BDRs, criptomoedas e previdência.

Transferências entre investimentos próprios não representam novos aportes.

### 4.4.3. Diversificação dos ativos

Avalia a distribuição do patrimônio entre classes de ativos: renda fixa, ações, FIIs, ETFs, BDRs, criptomoedas e previdência privada.

| Classes identificadas | Nota |
|---|---:|
| 1 | 20 |
| 2 | 40 |
| 3 | 60 |
| 4 | 80 |
| 5 ou mais | 100 |

A quantidade de classes deve ser acompanhada pela concentração da carteira. Para versões futuras, considerar o índice HHI:

```
HHI = SUM(participacaoClasse²)
```

Não incentivar diversificação artificial ou investimentos desnecessários apenas para aumentar a pontuação.

## 4.5. Planejamento Financeiro — 10%

Objetivo: avaliar a organização dos objetivos e a existência de planejamento de longo prazo.

| Indicador | Peso |
|---|---:|
| Progresso dos objetivos | 60% |
| Planejamento de longo prazo | 40% |

### 4.5.1. Progresso dos objetivos

```
GoalProgress = (ValorAcumulado / ValorObjetivo) * 100     // limitado a 100 por objetivo
GoalScore    = SUM(Progress * Importance) / SUM(Importance)
```

Importância: Alta = 3, Média = 2, Baixa = 1.

### 4.5.2. Planejamento de longo prazo

Quatro critérios, cada um valendo 25 pontos (a nota é a soma dos critérios atendidos):

| Critério | Pontuação |
|---|---:|
| Possui objetivos financeiros cadastrados | 25 |
| Possui objetivos com prazo definido | 25 |
| Possui metas de aportes recorrentes | 25 |
| Acompanha regularmente a evolução | 25 |

# 5. Tratamento de dados e situações especiais

## 5.1. Dados insuficientes

A ausência de dados não deve ser interpretada como uma situação financeira ruim.

| Indicador | Histórico necessário |
|---|---|
| Reserva de emergência | Dados atuais |
| Cobertura da reserva | Dados atuais |
| Estabilidade da renda | 6 meses |
| Gastos x receita | 3 meses |
| Cumprimento do orçamento | 3 meses |
| Taxa de poupança | 3 meses |
| Comprometimento com dívidas | Dados atuais |
| Utilização do crédito | Dados atuais |
| Dívidas de alto custo | Dados atuais |
| Evolução patrimonial | 2 registros com intervalo mínimo de 3 meses |
| Taxa de investimento | 3 meses |
| Diversificação | Dados atuais |
| Progresso dos objetivos | Dados atuais |
| Planejamento de longo prazo | Dados atuais |

Quando não houver dados suficientes, utilizar o status `insufficient_data`.

## 5.2. Indicadores não aplicáveis

Utilizar o status `not_applicable`. Exemplos:

- Não possui cartão: utilização do crédito não aplicável.
- Não possui dívidas: indicadores de endividamento recebem 100 pontos.
- Não possui dívidas de alto custo: recebe 100 pontos.
- Não possui patrimônio investido: diversificação não aplicável até existir patrimônio investido suficiente para avaliação.

Indicadores não aplicáveis devem ter seus pesos redistribuídos proporcionalmente entre os indicadores aplicáveis do mesmo pilar.

## 5.3. Estados dos indicadores

Todo indicador deverá possuir um dos seguintes estados:

- `calculated`: cálculo concluído.
- `insufficient_data`: dados insuficientes.
- `not_applicable`: indicador não aplicável.
- `error`: falha durante o cálculo.

Não transformar automaticamente `error` ou `insufficient_data` em zero.

## 5.4. Proteções matemáticas

Implementar obrigatoriamente proteção contra: divisão por zero, valores nulos, valores negativos, ausência de histórico, limites superiores e inferiores, arredondamento inconsistente, moedas diferentes, dados duplicados e transferências entre contas próprias.

Todos os cálculos financeiros devem utilizar precisão decimal, evitando erros de ponto flutuante (no IthringVest: `int`/`BigInt`, veja a seção 0).

# 6. Períodos de análise

| Indicador | Período |
|---|---|
| Reserva de emergência | Atual |
| Cobertura da reserva | Atual |
| Estabilidade da renda | 6 meses |
| Gastos x receita | 3 meses |
| Cumprimento do orçamento | 3 meses |
| Taxa de poupança | 3 meses |
| Comprometimento com dívidas | Atual |
| Utilização do crédito | Atual |
| Dívidas de alto custo | Atual |
| Evolução patrimonial | 6 meses |
| Taxa de investimento | 3 meses |
| Diversificação | Atual |
| Progresso dos objetivos | Atual |
| Planejamento de longo prazo | Atual |

Utilizar meses completos como padrão, evitando que um mês incompleto distorça a avaliação.

# 7. Arquitetura de implementação

Antes de implementar, analisar a arquitetura atual do projeto e identificar a estrutura de Clean Architecture, as entidades e modelos financeiros, repositórios e fontes de dados, gerenciamento de estado, serviços de contas, transações, cartões e investimentos, e as convenções de nomenclatura e testes.

Não criar uma arquitetura paralela nem duplicar funcionalidades existentes (veja a seção 0).

## 7.1. Organização lógica sugerida

- **Domínio** (`lib/core/domain`): avaliação, pilar, indicador, status, nível, matriz versionada, calculadora (pura) e UseCase.
- **Dados** (`lib/core/data`): model, data source, repo (contrato + `Impl`) e mapeamentos.
- **Apresentação** (`lib/modules/<feature>/app` e `lib/design_system/widgets`): dashboard de saúde financeira, detalhamento dos pilares e indicadores, pontos positivos, pontos a melhorar, recomendações e histórico.

## 7.2. Separação de responsabilidades

- O motor de cálculo não depende de Flutter, widgets ou componentes visuais.
- As regras de pontuação ficam isoladas e testáveis sem inicializar a interface.
- A camada de apresentação **não** implementa fórmulas financeiras.

# 8. Contrato de retorno do motor

O resultado da avaliação deverá conter: pontuação geral, classificação geral, status da avaliação, confiabilidade dos dados, pontuação e peso de cada pilar, pontuação, peso e status de cada indicador, justificativa do resultado, pontos positivos, pontos a melhorar e recomendações.

Modelo conceitual (referência; adaptar aos padrões de entidades — `Equatable`, enums — do projeto):

```dart
class FinancialHealthEvaluation {
  final double? score;
  final FinancialHealthLevel? level;
  final EvaluationStatus status;
  final double dataConfidence;
  final List<PillarResult> pillars;
  final DateTime evaluatedAt;
  final int matrixVersion;
}

class PillarResult {
  final String pillarId;
  final double? score;
  final double weight;
  final List<IndicatorResult> indicators;
}

class IndicatorResult {
  final String indicatorId;
  final double? score;
  final double weight;
  final IndicatorStatus status;
  final String? explanation;          // i18n key
  final List<String> recommendations; // i18n keys
}
```

# 9. Histórico e versionamento

A avaliação deve ser persistida para permitir comparação histórica. Cada avaliação registra: identificador do usuário, data da avaliação (ISO 8601 UTC), pontuação geral, pontuação de cada pilar, pontuação e status de cada indicador, confiabilidade da avaliação e versão da matriz utilizada.

- Não recalcular avaliações históricas automaticamente quando a matriz for alterada.
- A matriz deve possuir versionamento explícito.
- Persistir avaliações é mudança de esquema: regra no console do Firebase e, após o lançamento, migration no liquibase.

# 10. Recomendações automáticas

O motor identifica os indicadores com menor pontuação e gera recomendações relacionadas às suas regras de negócio:

| Condição | Recomendação |
|---|---|
| Reserva inferior a 3 meses | Comece a construir sua reserva de emergência |
| Gastos superiores a 80% da renda | Revise suas despesas e identifique oportunidades de economia |
| Taxa de poupança negativa | Suas despesas estão superando suas receitas |
| Utilização do crédito acima de 70% | Procure reduzir o saldo comprometido nos cartões |
| Dívidas de alto custo existentes | Priorize a redução das dívidas com juros elevados |
| Ausência de investimentos | Comece a planejar seus primeiros aportes |
| Alta concentração patrimonial | Avalie a distribuição do seu patrimônio |
| Objetivos sem prazo definido | Estabeleça prazos para suas metas financeiras |

- As recomendações devem ser construtivas e não julgadoras.
- Não apresentar recomendações quando os dados forem insuficientes para fundamentá-las.

# 11. Testes obrigatórios

Testes unitários para **cada indicador** individualmente, além de:

- **Cálculos:** pontuação mínima, máxima, valores intermediários, interpolação, normalização dos pesos, cálculo dos cinco pilares e cálculo geral.
- **Situações especiais:** usuário sem dívidas, sem cartão, sem investimentos, sem objetivos, sem histórico; receita igual a zero; patrimônio anterior igual a zero e negativo; valores nulos; transferências próprias; moedas diferentes.
- **Classificação:** pontuação 0, 49, 50, 69, 70, 89, 90 e 100.
- **Integridade:** pesos dos pilares totalizam 100%; pesos internos de cada pilar totalizam 100%; nenhuma nota abaixo de 0 ou acima de 100; nenhuma avaliação incompleta apresentada como definitiva; alterações na matriz não modificam avaliações históricas.

Somam-se a eles os testes de widget, golden (light e dark) e integração exigidos pelo projeto.

# 12. Critérios de aceite

- [ ] Os cinco pilares estão implementados.
- [ ] Os 14 indicadores estão implementados.
- [ ] Todos os pesos estão configurados corretamente.
- [ ] Todas as fórmulas estão implementadas.
- [ ] Todos os estados dos indicadores estão tratados.
- [ ] A pontuação geral está funcionando.
- [ ] As classificações estão funcionando.
- [ ] As recomendações estão sendo geradas.
- [ ] O histórico está sendo persistido.
- [ ] O versionamento da matriz está implementado.
- [ ] Os testes unitários cobrem as regras de negócio.
- [ ] A interface consome os resultados do domínio.
- [ ] Não há duplicidade no cálculo de receitas, despesas, transferências ou aportes.

# 13. Instruções para agentes de IA

1. Leia integralmente este documento antes de iniciar.
2. Analise a arquitetura existente do IthringVest (seção 0).
3. Identifique as entidades e fontes de dados já disponíveis.
4. Reutilize os serviços e repositórios existentes sempre que possível (`AccountAggregator`, `QuoteSnapshot`/`QuoteConverter`, `MonthlySummaryEntity`, `AnalysisUseCase`, stores MobX).
5. Não crie dados fictícios para preencher informações ausentes.
6. Não implemente regras financeiras diretamente nos widgets.
7. Não use `setState` como solução de gerenciamento de estado (use Cubit/MobX).
8. Siga os padrões de Clean Architecture, MobX e Cubit do projeto.
9. Componentes visuais compartilhados em `lib/design_system/widgets`; os da feature em `lib/modules/<feature>/app/widgets`.
10. Crie testes para todas as regras de cálculo.
11. Não altere funcionalidades financeiras existentes sem necessidade.
12. Não introduza dependências externas sem aprovação.
13. Não altere pesos ou limites da matriz sem autorização (toda mudança gera nova versão da matriz).
14. Diante de regra ambígua ou informação financeira indisponível, documente o problema e peça esclarecimento em vez de inventar uma regra.
15. Implemente de forma incremental, mantendo o projeto compilável.

## Ordem recomendada de implementação

1. **Domínio:** entidades e enums, cinco pilares, 14 indicadores, motor de cálculo e testes unitários.
2. **Integração:** contas, lançamentos, cartões, investimentos e objetivos; validar disponibilidade e consistência dos dados.
3. **Persistência:** estrutura de histórico, versionamento da matriz e persistência das avaliações.
4. **Apresentação:** dashboard de saúde financeira, pilares, indicadores, pontos positivos e melhorias, recomendações e evolução histórica.
5. **Validação:** testes, cenários reais simulados, ausência de dupla contagem e consistência entre domínio, persistência e interface.

# 14. Diretriz final

O Financial Health Engine deve ser desenvolvido como um módulo independente, escalável e preparado para futuras versões da matriz.

O objetivo não é simplesmente atribuir uma nota ao usuário, mas transformar os dados financeiros do IthringVest em informações úteis que ajudem o usuário a compreender sua situação financeira, identificar problemas e tomar decisões melhores.

**Princípio central do IthringVest: Controle patrimônio. Conquiste liberdade.**

# 15. Decisões da matriz v1 e pendências

## 15.1. Decisões tomadas (matriz v1)

Estas decisões **prevalecem** sobre o texto das seções anteriores. Mudar qualquer uma delas é mudança de
matriz: aumente `FinancialHealthMatrix.version` (veja a seção 9) e atualize esta tabela.

| Tema | Decisão |
|---|---|
| Classificação (3) | 4 níveis (`FinancialHealthLevelEnum.fromScore`): 0–49 Ruim, 50–69 Mediano, 70–89 Bom, 90–100 Muito bom. Substituem os 3 níveis antigos. |
| Avaliação incompleta (2.3) | Com pilar pendente, a avaliação é `isComplete = false` e a nota exibida é a média ponderada **só dos pilares com nota** (pesos renormalizados), com o aviso "Avaliação incompleta" e a confiabilidade. Sem nenhum pilar com nota, não há nota ("—"). |
| Confiabilidade (8) | % do peso da matriz (peso do pilar × peso do indicador) cujos indicadores estão `calculated` ou `not_applicable`, truncado. |
| Escala interna | Notas e percentuais em inteiro na escala ×100 (10000 = 100 pontos / 100%); média ponderada com `BigInt` e half-even (`QuoteConverter.divideHalfEven`); a nota geral é arredondada para o inteiro mais próximo num único ponto (`FinancialHealthCalculator.overallScore`). O CV da renda usa `double` só sobre a razão (não é dinheiro). |
| Faixas sem cobertura no guia | Taxa de poupança entre 0% e 1% → 10; taxa de investimento abaixo de 1% → 0; evolução patrimonial entre −1% e 0% → 30. As faixas ficam em `FinancialHealthMatrix`. |
| Meses completos | O mês corrente **nunca** entra nos indicadores de período. Os totais dos meses passados vêm do resumo mensal (`MonthlySummaryEntity`, cache local, 6 meses completos). Um mês sem categorias conta como sem dados. |
| Gastos x receita, poupança e investimento (4.2.1, 4.2.3, 4.4.2) | Razão das **somas** dos 3 meses completos (não média de razões). Despesas = essenciais + não essenciais (categorias); aportes **não** são despesa; transferências não entram (não passam pelas categorias). Sem receita e sem despesa → `insufficient_data`; sem receita com despesa → nota 0. Aportes = compras − vendas de investimento do mês. |
| Cumprimento do orçamento (4.2.2) | Categorias de despesa com limite > 0 e gasto > 0 nos 3 meses completos, comparadas na moeda da própria categoria. |
| Meta e base da reserva (4.1.1, 4.1.2) | Meta = `settings.qtd_months_emergency_reserve` do usuário (padrão 6) × média dos gastos essenciais dos 3 últimos meses completos; sem esse histórico, o gasto essencial do mês corrente. |
| Liquidez da reserva (4.1.1) | Só a conta do tipo `emergency_reserve` (inclusive subconta), convertida para a moeda do usuário; sem cotação → `insufficient_data`. |
| Dívidas (4.3.1, 4.3.3) | Passivos são V2: os dois indicadores ficam `insufficient_data` (nunca 0 nem 100). |
| Utilização do crédito (4.3.2) | Gasto ÷ limite dos cartões **ativos**, convertidos para a moeda do usuário; sem cartão ativo → `not_applicable` (com isso o pilar Crédito fica pendente e a avaliação, incompleta). |
| Evolução patrimonial (4.4.1) | Simples: `(atual − anterior) ÷ anterior`, com o patrimônio gravado no registro mais antigo entre 3 e 6 meses atrás (mesma moeda). Anterior ≤ 0 ou sem registro → `insufficient_data`. Patrimônio = contas ativas na moeda do usuário; moedas sem cotação ficam fora e o indicador é marcado como parcial. |
| Diversificação (4.4.3) | Pelo `type_account` da conta (`AssetClassEnum`): renda fixa = `cdi`, `lci_lca`, `treasury_bonds`; ações = `stock`; FIIs = `fii`; ETFs = `etf`; BDRs = `bdr`; cripto = `bitcoin`, `ethereum`, `usdc`; previdência = `retirement`; `international` é a 8ª classe. Não contam: `checking_account`, `savings`, `cash`, `emergency_reserve`. Só contas de investimento ativas com valor > 0; sem nenhuma → `not_applicable`. Sem migration no liquibase. |
| Objetivos (4.5) | Coleção `goals/{uid}/{uid}/{id}` (veja `product-context.md` §7.1). Acumulado = valor da conta vinculada (com as subcontas, se for pai), convertido para a moeda do objetivo; sem cotação, o objetivo fica fora e o indicador é parcial. Sem objetivos → progresso `not_applicable`. |
| Planejamento de longo prazo (4.5.2) | Critérios: tem objetivo; tem objetivo com prazo; tem objetivo com aporte mensal planejado; "acompanha regularmente" = pelo menos um lançamento (de qualquer tipo) em **cada um** dos 3 últimos meses completos. Sem objetivos **e** sem os 3 meses completos de histórico, o indicador fica `insufficient_data` (um usuário sem dados não recebe nota, em vez de 0/Ruim). |
| Histórico (9) | Firestore `financial_health/{uid}/{uid}/{yyyy-MM}`, **um documento por mês**. Só o mês corrente é sobrescrito (quando a avaliação muda); meses passados nunca são recalculados. Guarda nota, nível, status, confiabilidade, pilares e indicadores (nota, status, valor, peso, parcial), patrimônio + `coin_acronym`, `matrix_version` e `evaluated_at`. |
| Recomendações (10) | Chaves i18n, ordenadas pela nota do indicador relacionado; nunca geradas para indicador sem dados. |
| Navegação | Tela empilhada (`/financial-health`), aberta pelo card de score do dashboard, da análise e das categorias; os objetivos ficam na aba Objetivos do Planejamento (bottom bar), também aberta pelo detalhe do pilar Planejamento. |

## 15.2. Pendências (sem regra — pergunte)

| Tema | Situação |
|---|---|
| Dívidas / passivos (V2) | Quando houver passivos: fórmula de parcelas mensais, quais dívidas são de alto custo e `TotalLiabilities` no patrimônio. |
| Evolução patrimonial ajustada por fluxos externos (4.4.1) | A v1 usa a evolução simples; falta a fórmula do ajuste por aportes/retiradas. |
| Patrimônio anterior ≤ 0 (4.4.1) | Falta a regra alternativa (evolução absoluta × renda); hoje fica `insufficient_data`. |
| Concentração da carteira (4.4.3, HHI) | Ainda não considerada; a recomendação "alta concentração" sai só com 1 classe. |
| Mínimo de "patrimônio investido suficiente" (5.2) | Hoje qualquer valor > 0 conta. |
| Reserva em outras contas líquidas (4.1.1) | Hoje só a conta `emergency_reserve`. |
