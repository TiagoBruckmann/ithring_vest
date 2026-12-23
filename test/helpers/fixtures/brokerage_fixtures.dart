import 'package:ithring_vest/core/domain/entities/brokerage_import_item.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_note_entity.dart';
import 'package:ithring_vest/core/domain/entities/brokerage_operation_entity.dart';
import 'package:ithring_vest/core/domain/entities/type_account_entity.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';
import 'package:ithring_vest/core/domain/enums/investment_operation_enum.dart';

import 'domain_fixtures.dart';

// Texts of real brokerage notes as extracted from the PDF, anonymized: the client data (name,
// document, address and account) was replaced; the brokers, operations and values were kept.

/// SINACOR note (Rico): the operation comes before the header in the extracted text.
const ricoNotePage = '''
1-BOVESPA C VISTA BTGTEVA AUVP CI @ 1 116,50 116,50 D
NOTA DE NEGOCIAÇÃO
Nr. nota
138771925
Folha
1
Data pregão
22/06/2026
RICO INVESTIMENTOS - GRUPO XP
C.N.P.J: 13.434.335/0001-60
Cliente
CLIENTE TESTE
C.P.F./C.N.P.J/C.V.M./C.O.B.
000.000.000-00
Negócios realizados
Q Negociação C/V Tipo mercado Prazo Especificação do título Obs. (*) Quantidade Preço / Ajuste Valor Operação / Ajuste D/C
Resumo Financeiro
Valor líquido das operações 116,50 D
Taxa de liquidação 0,02 D
Taxa de Registro 0,00 D
Total CBLC 116,52 D
Emolumentos 0,00 D
Corretagem 0,00 D
I.R.R.F. s/ operações, base R\$0,00 0,00
Outras 0,00 D
Líquido para 24/06/2026 116,52 D
''';

/// SINACOR note (Nu Invest), one note per page.
const nubankFirstPage = '''
NOTA DE CORRETAGEM
Nr. Nota Folha Data pregão
5079 1 01/12/2026
NU INVEST CORRETORA DE VALORES S.A.
C.N.P.J.: 62.169.875/0001-79
Cliente
CLIENTE TESTE 000.000.000-00
Negócios realizados
B3 RF LISTADO C VISTA GRAO LFTB 2Y F11 @ 100 25,87 2.587,00 D
Resumo dos Negócios
Clearing
Valor líquido das operações 2.587,00 D
Taxa de liquidação/CCP 0,57 D
Bolsa
Emolumentos 0,12 D
Taxa de Transferência de Ativos 0,06 D
Corretagem
Clearing 0,00 D
Líquido para 02/12/2026 2.587,75 D
''';

const nubankSecondPage = '''
NOTA DE CORRETAGEM
Nr. Nota Folha Data pregão
4231 1 17/12/2026
NU INVEST CORRETORA DE VALORES S.A.
C.N.P.J.: 62.169.875/0001-79
Negócios realizados
B3 RF LISTADO C VISTA GRAO IPCA 2Y F11 @ 74 27,23 2.015,02 D
B3 RF LISTADO C VISTA GRAO LFTB 2Y F11 @ 130 26,05 3.386,50 D
Valor líquido das operações 5.401,52 D
Taxa de liquidação/CCP 1,20 D
Emolumentos 0,29 D
Taxa de Transferência de Ativos 0,12 D
Líquido para 18/12/2026 5.403,13 D
''';

/// Avenue trade confirmation of a purchase (USD).
const avenueBuyPage = '''
Confirmation Date : 4/17/2026
CLIENTE TESTE
Symbol Security A/CType Action Quantity Price Trade Date Settle Date Capacity
IE00BZ043R46.GB Ishares III Plc ORE GBL AGGRG BD UCITS ETF USD HGD C Buy 20 5.83 4/17/2026 4/21/2026 As Agent for Customer
 ACC Principal Amount \$116.60
Interest
Commission or Equivalent \$2.50
Transaction Fee \$0.00
Other Fees / Credits \$0.00
Net Amount \$119.10
Account Carried and Cleared by: Velocity Clearing, LLC Page 1 of 3
Transaction
Confirmation
AVENUE SECURITIES LLC
''';

/// Avenue trade confirmation of a sale: the amounts in parentheses are credits to the client.
const avenueSellPage = '''
Transaction
Confirmation
AVENUE SECURITIES LLC
Confirmation Date : 12/17/2026
Symbol Security A/CType Action Quantity Price Trade Date Settle Date Capacity
IE00B4NCWG09.GB Ishares Physical Metals PLC I SHARES PHYSICAL SILV C Sell -3 41.31 12/17/2026 12/21/2026 As Agent for Customer
ER ETC USD Principal Amount (\$123.93)
Interest
Commission or Equivalent \$5.00
Transaction Fee \$0.00
Other Fees / Credits \$0.00
Net Amount (\$118.93)
''';

/// Legal text of the other pages of the Avenue confirmation.
const avenueTermsPage = '''
Transaction Terms
Velocity Clearing LLC is a clearing broker-dealer registered with the Securities and Exchange Commission.
''';

BrokerageOperationEntity buildBrokerageOperation({
  InvestmentOperationEnum operation = InvestmentOperationEnum.buy,
  BrokerageMarketEnum market = BrokerageMarketEnum.spot,
  String security = "PETROBRAS PN N2",
  String ticker = "",
  double quantity = 100,
  int price = 3000,
  int grossAmount = 300000,
  bool isDayTrade = false,
}) {
  return BrokerageOperationEntity(
    operation: operation,
    market: market,
    security: security,
    ticker: ticker,
    quantity: quantity,
    price: price,
    grossAmount: grossAmount,
    isDayTrade: isDayTrade,
  );
}

/// Note with [operations] whose net value is calculated from [fees] and [irrf] (a balanced note).
BrokerageNoteEntity buildBrokerageNote({
  String id = "13434335000160_1",
  String number = "1",
  String brokerName = "Rico",
  DateTime? tradeDate,
  String coinAcronym = "BRL",
  List<BrokerageOperationEntity>? operations,
  int fees = 100,
  int irrf = 0,
  int? netAmount,
}) {
  final items = operations ?? [buildBrokerageOperation()];
  final total = items.fold(0, (sum, operation) => sum + operation.signedAmount);
  return BrokerageNoteEntity(
    id: id,
    brokerName: brokerName,
    number: number,
    tradeDate: tradeDate ?? DateTime(2026, 11, 10),
    coinAcronym: coinAcronym,
    operations: items,
    irrfAmount: irrf,
    netAmount: netAmount ?? total - fees - irrf,
  );
}

TypeAccountEntity buildInvestmentType({ String name = "default_type_account.stock", bool hasQtdStock = true, String? cryptoTicker }) {
  return TypeAccountEntity(
    id: name.split(".").last,
    name: name,
    decimalPlaces: 0,
    isInvestmentAccount: true,
    hasQtdStock: hasQtdStock,
    cryptoTicker: cryptoTicker,
    icon: testIcon,
    rate: 0,
  );
}

BrokerageImportItem buildImportItem({
  BrokerageOperationEntity? operation,
  String ticker = "PETR4",
  TypeAccountEntity? type,
  bool withType = true,
}) {
  return BrokerageImportItem(
    operation: operation ?? buildBrokerageOperation(),
    ticker: ticker,
    type: type ?? ( withType ? buildInvestmentType() : null ),
  );
}
