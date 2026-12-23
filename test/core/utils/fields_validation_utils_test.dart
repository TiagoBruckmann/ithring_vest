import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/utils/fields_validation_utils.dart';
import 'package:ithring_vest/session.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

/// `FieldsValidationUtils` translates its messages with `Session.globalContext` (legacy coupling),
/// so every test that reaches a message pumps the app shell first.
void main() {
  late FieldsValidationUtils validation;

  setUp( () {
    validation = FieldsValidationUtils();
  } );

  String tr( String key, { Map<String, String>? params } ) {
    final context = Session.globalContext.currentContext;
    if ( context == null ) {
      throw StateError( 'pumpApp must be called before translating' );
    }

    return FlutterI18n.translate( context, key, translationParams: params );
  }

  String requiredField( String fieldKey ) => tr( 'validations.required.field', params: {'field': tr( fieldKey )} );

  Future<void> pump( WidgetTester tester ) => pumpApp( tester, const SizedBox.shrink() );

  group( 'FieldsValidationUtils.hasUpperOrLowerCase', () {
    test( 'should be true only when the value has upper and lower case letters', () {
      // Assert
      expect( validation.hasUpperOrLowerCase( 'Abc' ), isTrue );
      expect( validation.hasUpperOrLowerCase( 'abc' ), isFalse );
      expect( validation.hasUpperOrLowerCase( 'ABC' ), isFalse );
    } );
  } );

  group( 'FieldsValidationUtils.hasNumber', () {
    test( 'should detect digits', () {
      // Assert
      expect( validation.hasNumber( 'abc1' ), isTrue );
      expect( validation.hasNumber( 'abc' ), isFalse );
    } );
  } );

  group( 'FieldsValidationUtils.validateName', () {
    testWidgets( 'should require the name', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validateName( '   ' ), requiredField( 'fields.name.label' ) );
    } );

    testWidgets( 'should reject a single name or a name with numbers', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validateName( 'Murtagh' ), tr( 'validations.invalid.name' ) );
      expect( validation.validateName( 'Murtagh 2nd' ), tr( 'validations.invalid.name' ) );
    } );

    testWidgets( 'should accept a full name', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validateName( ' Murtagh Morzansson ' ), isNull );
    } );
  } );

  group( 'FieldsValidationUtils.validateEmail', () {
    testWidgets( 'should require the e-mail', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validateEmail( '' ), requiredField( 'fields.email.label' ) );
    } );

    testWidgets( 'should reject e-mails without "@", without domain extension or with short parts', ( tester ) async {
      // Arrange
      await pump( tester );
      final invalid = tr( 'validations.invalid.email' );

      // Act / Assert
      expect( validation.validateEmail( 'murtagh.example.com' ), invalid );
      expect( validation.validateEmail( 'murtagh@examplecom' ), invalid );
      expect( validation.validateEmail( 'm@example.com' ), invalid );
      expect( validation.validateEmail( 'murtagh@e.com' ), invalid );
      expect( validation.validateEmail( 'murtagh@example.c' ), invalid );
      expect( validation.validateEmail( 'murtagh@@example.com' ), invalid );
    } );

    testWidgets( 'should show the max length message for e-mails longer than 254 characters (RFC 5321)', ( tester ) async {
      // Arrange
      await pump( tester );
      final email = '${'a' * 60}@${'b' * 60}.${'c' * 60}.${'d' * 60}.${'e' * 10}.com';

      // Act / Assert
      expect( email.length, greaterThanOrEqualTo( 255 ) );
      expect( validation.validateEmail( email ), tr( 'validations.invalid.email_max_500_characters' ) );
    } );

    testWidgets( 'should accept a valid e-mail', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validateEmail( ' murtagh@example.com ' ), isNull );
    } );
  } );

  group( 'FieldsValidationUtils.isPasswordValidLength', () {
    test( 'should accept passwords from 8 to 20 characters', () {
      // Assert
      expect( validation.isPasswordValidLength( 'a' * 7 ), isFalse );
      expect( validation.isPasswordValidLength( 'a' * 8 ), isTrue );
      expect( validation.isPasswordValidLength( 'a' * 20 ), isTrue );
      expect( validation.isPasswordValidLength( 'a' * 21 ), isFalse );
    } );
  } );

  group( 'FieldsValidationUtils.isValidPassword', () {
    test( 'should require length, special character, number, upper and lower case', () {
      // Assert
      expect( validation.isValidPassword( 'Abcdef1!' ), isTrue );
      expect( validation.isValidPassword( 'Abc1!' ), isFalse );
      expect( validation.isValidPassword( 'Abcdefg1' ), isFalse );
      expect( validation.isValidPassword( 'Abcdefg!' ), isFalse );
      expect( validation.isValidPassword( 'abcdef1!' ), isFalse );
    } );
  } );

  group( 'FieldsValidationUtils.validatePassword', () {
    testWidgets( 'should require the password', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validatePassword( '' ), requiredField( 'fields.password.label' ) );
    } );

    testWidgets( 'should require the confirmation when confirming', ( tester ) async {
      // Arrange
      await pump( tester );
      final expected = requiredField( 'fields.password.confirm_password' );

      // Act / Assert
      expect( validation.validatePassword( 'Abcdef1!', isConfirm: true ), expected );
      expect( validation.validatePassword( '', isConfirm: true, confirmPassword: 'Abcdef1!' ), expected );
    } );

    testWidgets( 'should reject a weak password', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validatePassword( 'abcdefgh' ), tr( 'validations.invalid.password' ) );
    } );

    testWidgets( 'should reject a different confirmation', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect(
        validation.validatePassword( 'Abcdef1!', isConfirm: true, confirmPassword: 'Abcdef2!' ),
        tr( 'validations.invalid.confirm_password' ),
      );
    } );

    testWidgets( 'should accept a valid password and a matching confirmation', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validatePassword( 'Abcdef1!' ), isNull );
      expect( validation.validatePassword( 'Abcdef1!', isConfirm: true, confirmPassword: ' Abcdef1! ' ), isNull );
    } );
  } );

  group( 'FieldsValidationUtils.validateNameAccount', () {
    testWidgets( 'should require, reject short and accept valid account names', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validateNameAccount( ' ' ), requiredField( 'fields.account_name.label' ) );
      expect( validation.validateNameAccount( 'Nu' ), tr( 'validations.invalid.account_name' ) );
      expect( validation.validateNameAccount( 'Nubank' ), isNull );
    } );
  } );

  group( 'FieldsValidationUtils.validateValueLimitCategory', () {
    testWidgets( 'should require a value greater than zero', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validateValueLimitCategory( '' ), requiredField( 'fields.value_limit_category.label' ) );
      expect( validation.validateValueLimitCategory( r'R$ 0,00' ), tr( 'validations.invalid.value_limit_category' ) );
      expect( validation.validateValueLimitCategory( r'R$ 0,01' ), isNull );
    } );
  } );

  group( 'FieldsValidationUtils.validateCardName', () {
    testWidgets( 'should require, reject short and accept valid card names', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validateCardName( '' ), requiredField( 'fields.card_name.label' ) );
      expect( validation.validateCardName( 'Nu' ), tr( 'validations.invalid.card_name' ) );
      expect( validation.validateCardName( 'Nubank Ultravioleta' ), isNull );
    } );
  } );

  group( 'FieldsValidationUtils.validateValueCreditCardLimit', () {
    testWidgets( 'should require a limit greater than zero', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validateValueCreditCardLimit( '' ), requiredField( 'fields.credit_card_limit.label' ) );
      expect( validation.validateValueCreditCardLimit( r'R$ 0,00' ), tr( 'validations.invalid.credit_card_limit' ) );
      expect( validation.validateValueCreditCardLimit( r'R$ 1.500,00' ), isNull );
    } );
  } );

  group( 'FieldsValidationUtils money ceiling (999.999.999.999,99)', () {
    testWidgets( 'should reject category and card limits above the ceiling, in the field currency', ( tester ) async {
      // Arrange
      await pump( tester );
      final aboveMax = tr( 'validations.invalid.amount_above_max' );

      // Act / Assert
      expect( validation.validateValueLimitCategory( r'R$ 1.000.000.000.000,00', thousandSeparator: '.', decimalSeparator: ',' ), aboveMax );
      expect( validation.validateValueCreditCardLimit( r'$ 1,000,000,000,000.00', thousandSeparator: ',', decimalSeparator: '.' ), aboveMax );
      expect( validation.validateValueCreditCardLimit( r'$ 999,999,999,999.99', thousandSeparator: ',', decimalSeparator: '.' ), isNull );
    } );

    testWidgets( 'should read the USD limit with its own separators (not as BRL)', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert: "$ 0.50" read as BRL would be 50 reais; with the USD separators it is 50 cents (> 0).
      expect( validation.validateValueCreditCardLimit( r'$ 0.50', thousandSeparator: ',', decimalSeparator: '.' ), isNull );
      expect( validation.validateValueCreditCardLimit( r'$ 0.00', thousandSeparator: ',', decimalSeparator: '.' ), tr( 'validations.invalid.credit_card_limit' ) );
    } );

    testWidgets( 'should accept any optional amount up to the ceiling, including zero', ( tester ) async {
      // Arrange
      await pump( tester );

      // Act / Assert
      expect( validation.validateAmount( r'R$ 0,00', thousandSeparator: '.', decimalSeparator: ',' ), isNull );
      expect( validation.validateAmount( r'R$ 999.999.999.999,99', thousandSeparator: '.', decimalSeparator: ',' ), isNull );
      expect( validation.validateAmount( r'R$ 1.000.000.000.000,00' ), tr( 'validations.invalid.amount_above_max' ) );
    } );
  } );
}
