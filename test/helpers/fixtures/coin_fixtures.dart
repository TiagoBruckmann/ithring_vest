import 'package:ithring_vest/core/domain/entities/coin_entity.dart';

const brl = CoinEntity.defaultBrl();

const usd = CoinEntity(
  name: "coins.USD",
  acronym: "USD",
  symbol: "\$",
  thousandSeparator: ",",
  decimalSeparator: ".",
  decimalPlaces: 2,
);

const jpy = CoinEntity(
  name: "coins.JPY",
  acronym: "JPY",
  symbol: "¥",
  thousandSeparator: ",",
  decimalSeparator: ".",
  decimalPlaces: 0,
);
