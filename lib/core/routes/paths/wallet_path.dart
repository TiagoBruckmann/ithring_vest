class WalletPath {
  static final _instance = WalletPath._();

  WalletPath._();

  factory WalletPath() => _instance;

  final String wallet = "/wallet";
  final String addAccount = "/add-account";
  final String addCard = "/add-card";
}
