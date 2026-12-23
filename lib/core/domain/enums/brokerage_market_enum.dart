/// Market of an operation of a brokerage note. Only the spot market (whole and fractional lots)
/// is imported for now; options, forward, futures and the other markets are [unsupported].
enum BrokerageMarketEnum {
  spot,
  fractional,
  unsupported;

  bool get isSupported => this != BrokerageMarketEnum.unsupported;

  /// Market of a SINACOR note line ("VISTA", "FRACIONARIO"); anything else is [unsupported].
  static BrokerageMarketEnum fromSinacor( String value ) {
    final market = value.trim().toUpperCase();
    if ( market == "VISTA" ) {
      return BrokerageMarketEnum.spot;
    }

    if ( market.startsWith("FRACION") ) {
      return BrokerageMarketEnum.fractional;
    }

    return BrokerageMarketEnum.unsupported;
  }
}
