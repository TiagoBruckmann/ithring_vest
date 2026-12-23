import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/services/language_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group( 'supportedLocale', () {
    test( 'should support en_US, pt_BR and pt_PT', () {
      // Assert
      expect( supportedLocale, const [Locale( 'en', 'US' ), Locale( 'pt', 'BR' ), Locale( 'pt', 'PT' )] );
    } );
  } );

  group( 'localizationsDelegate', () {
    test( 'should provide the material, cupertino and flutter_i18n delegates', () {
      // Act
      final delegates = localizationsDelegate.toList();

      // Assert
      expect( delegates, hasLength( 3 ) );
      expect( delegates[0], isA<MaterialLocalisationsDelegate>() );
      expect( delegates[1], isA<CupertinoLocalisationsDelegate>() );
      expect( delegates[2], isA<FlutterI18nDelegate>() );
    } );
  } );

  group( 'MaterialLocalisationsDelegate', () {
    const delegate = MaterialLocalisationsDelegate();

    test( 'should support every locale', () {
      // Assert
      expect( delegate.isSupported( const Locale( 'pt', 'BR' ) ), isTrue );
      expect( delegate.isSupported( const Locale( 'ja' ) ), isTrue );
    } );

    test( 'should load the default material localizations', () async {
      // Act
      final localizations = await delegate.load( const Locale( 'pt', 'BR' ) );

      // Assert
      expect( localizations, isA<DefaultMaterialLocalizations>() );
    } );

    test( 'should never reload', () {
      // Assert
      expect( delegate.shouldReload( const MaterialLocalisationsDelegate() ), isFalse );
    } );
  } );

  group( 'CupertinoLocalisationsDelegate', () {
    const delegate = CupertinoLocalisationsDelegate();

    test( 'should support every locale', () {
      // Assert
      expect( delegate.isSupported( const Locale( 'en', 'US' ) ), isTrue );
    } );

    test( 'should load the default cupertino localizations', () async {
      // Act
      final localizations = await delegate.load( const Locale( 'en', 'US' ) );

      // Assert
      expect( localizations, isA<DefaultCupertinoLocalizations>() );
    } );

    test( 'should never reload', () {
      // Assert
      expect( delegate.shouldReload( const CupertinoLocalisationsDelegate() ), isFalse );
    } );
  } );
}
