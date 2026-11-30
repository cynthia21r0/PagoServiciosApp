import '../config/app_config.dart';

class BackendValidators {
  BackendValidators._();

  static final RegExp _emailRegex =
      RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');
  static final RegExp _passwordStrengthRegex =
      RegExp(r'^(?=.*[0-9])(?=.*[a-z])(?=.*[A-Z])(?=.*[@#$%^&+=!._\-*]).*$');
  static final RegExp _phone10Regex = RegExp(r'^\d{10}$');
  static final RegExp _pin4Regex = RegExp(r'^\d{4}$');
  static final RegExp _otp6Regex = RegExp(r'^\d{6}$');
  static final RegExp _accountRegex = RegExp(r'^[A-Za-z0-9-]{1,50}$');
  static final RegExp _referenceRegex = RegExp(r'^[A-Za-z0-9]{1,30}$');
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final RegExp _amountFormatRegex = RegExp(r'^\d{1,8}(\.\d{1,2})?$');

  static String? validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El correo electrónico es obligatorio';
    if (!_emailRegex.hasMatch(v)) return 'Formato de correo inválido';
    return null;
  }

  static String? validateLoginPassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'La contraseña es obligatoria';
    }
    return null;
  }

  static String? validateRegisterPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'La contraseña es obligatoria';
    if (v.length < 8 || v.length > 12) {
      return 'La contraseña debe tener entre 8 y 12 caracteres';
    }
    if (!_passwordStrengthRegex.hasMatch(v)) {
      return 'Debe incluir mayúscula, minúscula, número y carácter especial (@#\$%^&+=!._-*)';
    }
    return null;
  }

  static String? validateRequiredText(String? value, String label, {int min = 2, int max = 50}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$label es obligatorio';
    if (v.length < min || v.length > max) {
      return '$label debe tener entre $min y $max caracteres';
    }
    return null;
  }

  static String? validateOptionalText(String? value, String label, {int max = 50}) {
    final v = value?.trim() ?? '';
    if (v.length > max) {
      return '$label no puede exceder $max caracteres';
    }
    return null;
  }

  static String? validateBirthDate(DateTime? date) {
    if (date == null) return 'La fecha de nacimiento es obligatoria';
    final now = DateTime.now();
    if (!date.isBefore(DateTime(now.year, now.month, now.day))) {
      return 'La fecha de nacimiento no puede ser futura';
    }
    int age = now.year - date.year;
    if (now.month < date.month || (now.month == date.month && now.day < date.day)) {
      age--;
    }
    if (age < 18) return 'El cliente debe ser mayor de 18 años';
    return null;
  }

  static String? validateCurp(String? value) {
    final v = value?.trim().toUpperCase() ?? '';
    if (v.isEmpty) return 'La CURP es obligatoria';
    if (v.length != 18) return 'La CURP debe contener exactamente 18 caracteres';
    return null;
  }

  static String? validateRfc(String? value) {
    final v = value?.trim().toUpperCase() ?? '';
    if (v.isEmpty) return 'El RFC es obligatorio';
    if (v.length < 12 || v.length > 13) {
      return 'El RFC debe contener 12 o 13 caracteres';
    }
    return null;
  }

  static String? validatePhone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El teléfono móvil es obligatorio';
    if (!_phone10Regex.hasMatch(v)) {
      return 'El teléfono debe contener exactamente 10 dígitos';
    }
    return null;
  }

  static String? validateExteriorNumber(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El número exterior es obligatorio';
    if (v.length > 20) return 'El número exterior no puede exceder 20 caracteres';
    return null;
  }

  static String? validatePostalCode(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El código postal es obligatorio';
    final cp = int.tryParse(v);
    if (cp == null || cp < 1000 || cp > 99999) {
      return 'El código postal debe estar entre 1000 y 99999';
    }
    return null;
  }

  static String? validateMonthlyIncome(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final parsed = double.tryParse(v);
    if (parsed == null || parsed < 0.01) {
      return 'El ingreso mensual debe ser mayor a 0';
    }
    return null;
  }

  static String? validateOtp(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El código OTP es obligatorio';
    if (!_otp6Regex.hasMatch(v)) return 'Ingresa un código de 6 dígitos';
    return null;
  }

  static String? validatePin4(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El NIP es obligatorio';
    if (!_pin4Regex.hasMatch(v)) {
      return 'El NIP debe tener exactamente 4 dígitos numéricos';
    }
    return null;
  }

  static String? validateAccountNumber(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El número de cuenta es obligatorio';
    if (!_accountRegex.hasMatch(v)) {
      return 'El número de cuenta tiene un formato inválido';
    }
    return null;
  }

  static String? validateTargetReferenceOrPhone({
    required String? value,
    required bool isReferencePayment,
    required bool isOpenAmount,
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El teléfono o referencia es obligatorio';
    if (!_referenceRegex.hasMatch(v)) {
      return 'Solo admite letras y números (máximo 30 caracteres)';
    }
    if (!isReferencePayment && !isOpenAmount && !_phone10Regex.hasMatch(v)) {
      return 'El teléfono debe contener exactamente 10 dígitos';
    }
    return null;
  }

  static String? validateOpenAmount(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Este servicio requiere indicar el monto a pagar';
    if (!_amountFormatRegex.hasMatch(v)) {
      return 'El monto admite máximo 8 enteros y 2 decimales';
    }
    final parsed = double.tryParse(v);
    if (parsed == null || parsed < AppConfig.minOpenAmount || parsed > AppConfig.maxOpenAmount) {
      return 'El monto debe estar entre \$${AppConfig.minOpenAmount.toStringAsFixed(2)} y \$${AppConfig.maxOpenAmount.toStringAsFixed(2)}';
    }
    return null;
  }

  static String? validateAuthorizationPinOrPassword(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El password o PIN de autorización es obligatorio';
    if (v.length > 72) return 'El password o PIN excede la longitud permitida';
    return null;
  }

  static bool isValidUuid(String value) => _uuidRegex.hasMatch(value);
}
