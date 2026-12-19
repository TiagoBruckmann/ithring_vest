import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/asset_class_enum.dart';

void main() {
  group( 'AssetClassEnum.fromTypeAccount', () {
    final classes = <String, AssetClassEnum>{
      "cdi": AssetClassEnum.fixedIncome,
      "lci_lca": AssetClassEnum.fixedIncome,
      "treasury_bonds": AssetClassEnum.fixedIncome,
      "stock": AssetClassEnum.stocks,
      "fii": AssetClassEnum.realEstateFunds,
      "etf": AssetClassEnum.etfs,
      "bdr": AssetClassEnum.bdrs,
      "bitcoin": AssetClassEnum.crypto,
      "ethereum": AssetClassEnum.crypto,
      "usdc": AssetClassEnum.crypto,
      "retirement": AssetClassEnum.retirement,
      "international": AssetClassEnum.international,
    };

    for ( final entry in classes.entries ) {
      test( 'should map ${entry.key} to ${entry.value.name} with and without the prefix', () {
        // Act / Assert
        expect(AssetClassEnum.fromTypeAccount(entry.key), entry.value);
        expect(AssetClassEnum.fromTypeAccount("default_type_account.${entry.key}"), entry.value);
      } );
    }

    test( 'should ignore surrounding spaces', () {
      // Act / Assert
      expect(AssetClassEnum.fromTypeAccount("  default_type_account.stock "), AssetClassEnum.stocks);
    } );

    for ( final type in ["checking_account", "savings", "cash", "emergency_reserve"] ) {
      test( 'should return null for the non-investment type $type', () {
        // Act / Assert
        expect(AssetClassEnum.fromTypeAccount("default_type_account.$type"), isNull);
        expect(AssetClassEnum.fromTypeAccount(type), isNull);
      } );
    }

    test( 'should return null for an unknown or empty type', () {
      // Act / Assert
      expect(AssetClassEnum.fromTypeAccount("default_type_account.unknown"), isNull);
      expect(AssetClassEnum.fromTypeAccount(""), isNull);
    } );
  } );
}
