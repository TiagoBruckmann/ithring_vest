import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/brokerage_market_enum.dart';

void main() {
  group( 'BrokerageMarketEnum.fromSinacor', () {
    test( 'should read the spot and fractional markets and flag the others', () {
      expect(BrokerageMarketEnum.fromSinacor(" vista "), BrokerageMarketEnum.spot);
      expect(BrokerageMarketEnum.fromSinacor("FRACIONARIO"), BrokerageMarketEnum.fractional);
      expect(BrokerageMarketEnum.fromSinacor("OPCAO DE COMPRA"), BrokerageMarketEnum.unsupported);
    } );

    test( 'should tell the supported markets', () {
      expect(BrokerageMarketEnum.spot.isSupported, isTrue);
      expect(BrokerageMarketEnum.fractional.isSupported, isTrue);
      expect(BrokerageMarketEnum.unsupported.isSupported, isFalse);
    } );
  } );
}
