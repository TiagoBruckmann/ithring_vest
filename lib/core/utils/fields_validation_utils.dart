import 'package:flutter_i18n/flutter_i18n.dart';
import 'package:ithring_vest/session.dart';
import 'package:validadores/ValidarEmail.dart';

class FieldsValidationUtils {

  /// Maximum e-mail length (RFC 5321). Longer values are rejected before the format check.
  static const int _maxEmailLength = 254;

  bool hasUpperOrLowerCase( String value ) {
    final hasUpperCase = RegExp(r'[A-Z]');
    final hasLowerCase = RegExp(r'[a-z]');

    return hasUpperCase.hasMatch(value) && hasLowerCase.hasMatch(value);
  }

  bool hasNumber( String value ) {
    final hasNumber = RegExp(r'[0-9]');
    return hasNumber.hasMatch(value);
  }

  String? validateName( String value ) {
    value = value.trim();

    if ( value.isEmpty ) {
      return _translateErrorMessage("validations.required.field", params: {
        "field": _translateErrorMessage("fields.name.label"),
      });
    }

    final hasNumberVar = hasNumber(value);
    final hasSpace = value.contains(" ");

    if ( !hasSpace || hasNumberVar ) {
      return _translateErrorMessage("validations.invalid.name");
    }

    return null;

  }

  String? validateEmail( String value ) {
    value = value.trim();

    if ( value.isEmpty ) {
      return _translateErrorMessage("validations.required.field", params: {
        "field": _translateErrorMessage("fields.email.label"),
      });
    }

    if ( !value.contains("@") ) {
      return _translateErrorMessage("validations.invalid.email");
    }

    final beforeAt = value.split("@")[0].trim();
    final afterAt = value.split("@")[1].trim();
    String afterAtBeforeDot = "";
    String afterDot = "";
    if ( afterAt.contains(".") ) {
      afterAtBeforeDot = afterAt.split(".")[0].trim();
      afterDot = afterAt.split(".")[1].trim();
    }

    // Checked before the format so the user sees the specific message (EmailValidator also rejects it).
    if ( value.length > _maxEmailLength ) {
      return _translateErrorMessage("validations.invalid.email_max_500_characters");
    }

    if ( !EmailValidator.validate(value) || beforeAt.length < 2 || afterAtBeforeDot.length < 2 || afterDot.length < 2 ) {
      return _translateErrorMessage("validations.invalid.email");
    }

    return null;

  }

  bool isPasswordValidLength( String password ) {
    return password.trim().length >= 8 && password.trim().length <= 20;
  }

  bool isValidPassword( String password ) {
    password = password.trim();
    final hasUpperOrLowerCaseVar = hasUpperOrLowerCase(password);
    final hasNumberVar = hasNumber(password);

    final specialCharacters = RegExp(r'''[!"#$%&\'()*+,\-./:;<=>?@[\\\]^_`{|}~]''');

    if ( !isPasswordValidLength(password) || !specialCharacters.hasMatch(password) || !hasNumberVar || !hasUpperOrLowerCaseVar ) {
      return false;
    }

    return true;
  }

  String? validatePassword( String password, { bool isConfirm = false, String confirmPassword = "" } ) {
    password = password.trim();
    confirmPassword = confirmPassword.trim();

    if ( password.isEmpty || ( isConfirm && confirmPassword.isEmpty ) ) {
      if ( isConfirm ) {
        return _translateErrorMessage("validations.required.field", params: {
          "field": _translateErrorMessage("fields.password.confirm_password"),
        });
      }

      return _translateErrorMessage("validations.required.field", params: {
        "field": _translateErrorMessage("fields.password.label"),
      });
    }

    if ( !isValidPassword(password) ) {
      return _translateErrorMessage("validations.invalid.password");
    }

    if ( isConfirm && password != confirmPassword.trim()) {
      return _translateErrorMessage("validations.invalid.confirm_password");
    }

    return null;
  }

  String? validateNameAccount( String value ) {
    value = value.trim();

    if ( value.isEmpty ) {
      return _translateErrorMessage("validations.required.field", params: {
        "field": _translateErrorMessage("fields.account_name.label"),
      });
    }

    if ( value.length < 3 ) {
      return _translateErrorMessage("validations.invalid.account_name");
    }

    return null;
  }

  String? validateValueLimitCategory( String value ) {
    value = value.trim();

    if ( value.isEmpty ) {
      return _translateErrorMessage("validations.required.field", params: {
        "field": _translateErrorMessage("fields.value_limit_category.label"),
      });
    }

    final numberValue = Session.coinFormatter.maskToInt(value);
    if ( numberValue <= 0 ) {
      return _translateErrorMessage("validations.invalid.value_limit_category");
    }

    return null;
  }

  String? validateCardName( String value ) {
    value = value.trim();

    if ( value.isEmpty ) {
      return _translateErrorMessage("validations.required.field", params: {
        "field": _translateErrorMessage("fields.card_name.label"),
      });
    }

    if ( value.length < 3 ) {
      return _translateErrorMessage("validations.invalid.card_name");
    }

    return null;
  }

  String? validateValueCreditCardLimit( String value ) {
    value = value.trim();

    if ( value.isEmpty ) {
      return _translateErrorMessage("validations.required.field", params: {
        "field": _translateErrorMessage("fields.credit_card_limit.label"),
      });
    }

    final numberValue = Session.coinFormatter.maskToInt(value);
    if ( numberValue <= 0 ) {
      return _translateErrorMessage("validations.invalid.credit_card_limit");
    }

    return null;
  }

  String _translateErrorMessage( String errorMessage, { Map<String, String>? params }) {
    return FlutterI18n.translate(Session.globalContext.currentContext!, errorMessage, translationParams: params);
  }

}
