import 'package:flutter/services.dart';
import '../config/app_config.dart';

class PasswordChecklistStatus {
  const PasswordChecklistStatus({
    required this.lengthOk,
    required this.hasUpper,
    required this.hasLower,
    required this.hasNumber,
    required this.hasSpecial,
    required this.noSpaces,
  });

  final bool lengthOk;
  final bool hasUpper;
  final bool hasLower;
  final bool hasNumber;
  final bool hasSpecial;
  final bool noSpaces;

  bool get hasDigit => hasNumber;

  bool get allMet =>
      lengthOk && hasUpper && hasLower && hasNumber && hasSpecial && noSpaces;
}

class MonthlyIncomeRange {
  const MonthlyIncomeRange({
    required this.value,
    required this.label,
  });

  final double value;
  final String label;
}

class BackendValidators {
  BackendValidators._();

  static const List<String> occupationsCatalog = [
    'Estudiante',
    'Empleado',
    'Profesionista Independiente',
    'Comerciante',
    'Empresario',
    'Servidor Público',
    'Docente',
    'Ingeniero',
    'Médico',
    'Abogado',
    'Contador',
    'Técnico',
    'Hogar',
    'Jubilado',
    'Desempleado',
    'Otro',
  ];

  static const List<MonthlyIncomeRange> monthlyIncomeRanges = [
    MonthlyIncomeRange(value: 5000.0, label: 'Menos de \$5,000 MXN'),
    MonthlyIncomeRange(value: 7500.0, label: '\$5,000 a \$10,000 MXN'),
    MonthlyIncomeRange(value: 15000.0, label: '\$10,001 a \$20,000 MXN'),
    MonthlyIncomeRange(value: 27500.0, label: '\$20,001 a \$35,000 MXN'),
    MonthlyIncomeRange(value: 42500.0, label: '\$35,001 a \$50,000 MXN'),
    MonthlyIncomeRange(value: 75000.0, label: '\$50,001 a \$100,000 MXN'),
    MonthlyIncomeRange(value: 100001.0, label: 'Más de \$100,000 MXN'),
  ];

  static final RegExp _emailFormatRegex =
      RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@(?:gmail|hotmail|outlook)\.(?:com|mx|com\.mx)$',
    caseSensitive: false,
  );
  static final RegExp _passwordStrengthRegex =
      RegExp(r'^(?=.*[0-9])(?=.*[a-z])(?=.*[A-Z])(?=.*[@#$%^&+=!._\-*]).*$');
  static final RegExp _phone10Regex = RegExp(r'^[1-9]\d{9}$');
  static final RegExp _repeatedDigitsPhoneRegex = RegExp(r'^(\d)\1{9}$');
  static final RegExp _pin4Regex = RegExp(r'^\d{4}$');
  static final RegExp _otp6Regex = RegExp(r'^\d{6}$');
  static final RegExp _cp5Regex = RegExp(r'^\d{5}$');
  static final RegExp _digitsOnlyRegex = RegExp(r'^\d+$');
  static final RegExp _hasDigitsRegex = RegExp(r'\d');
  static final RegExp _lettersOnlyRegex =
      RegExp(r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ'\-\s]+$");
  static final RegExp _curpRegex = RegExp(
    r'^[A-Z][AEIOUX][A-Z]{2}\d{2}(?:0[1-9]|1[0-2])(?:0[1-9]|[12]\d|3[01])[HM](?:AS|BC|BS|CC|CS|CH|CL|CM|DF|DG|GT|GR|HG|JC|MC|MN|MS|NT|NL|OC|PL|QT|QR|SP|SL|SR|TC|TS|TL|VZ|YN|ZS|NE)[B-DF-HJ-NP-TV-Z]{3}[A-Z0-9]\d$',
  );
  static final RegExp _rfcRegex = RegExp(
    r'^[A-ZÑ&]{3,4}\d{2}(?:0[1-9]|1[0-2])(?:0[1-9]|[12]\d|3[01])[A-Z0-9]{2}[A0-9]$',
  );
  static final RegExp _accountRegex = RegExp(r'^[A-Za-z0-9-]{1,50}$');
  static final RegExp _referenceRegex = RegExp(r'^\d{1,10}$');
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final RegExp _amountFormatRegex = RegExp(r'^\d{1,8}(\.\d{1,2})?$');

  static const Set<String> _lowercaseParticles = {
    'de',
    'del',
    'la',
    'las',
    'los',
    'y',
    'e',
    'en',
    'a',
    'al',
  };

  /// Converts text to Title Case while trimming and collapsing multiple spaces.
  static String toTitleCase(String input) {
    final cleaned = input.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) return '';
    final words = cleaned.split(' ');
    final formatted = <String>[];
    for (var i = 0; i < words.length; i++) {
      final lower = words[i].toLowerCase();
      if (lower.isEmpty) continue;
      if (i > 0 && _lowercaseParticles.contains(lower)) {
        formatted.add(lower);
      } else {
        formatted.add(lower[0].toUpperCase() + lower.substring(1));
      }
    }
    return formatted.join(' ');
  }

  /// Preserves trailing space while typing interactively.
  static String toTitleCaseLive(String input) {
    if (input.isEmpty) return '';
    final hasTrailingSpace = input.endsWith(' ');
    final collapsed = input.replaceAll(RegExp(r'^\s+'), '').replaceAll(RegExp(r'\s+'), ' ');
    if (collapsed.isEmpty) return '';
    final trimmed = collapsed.trimRight();
    final formatted = toTitleCase(trimmed);
    return hasTrailingSpace ? '$formatted ' : formatted;
  }

  static bool hasDigits(String value) => _hasDigitsRegex.hasMatch(value);

  static bool isValidTitleCase(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return false;
    return trimmed == toTitleCase(trimmed);
  }

  static PasswordChecklistStatus evaluatePasswordChecklist(String value) {
    return PasswordChecklistStatus(
      lengthOk: value.length >= 8 && value.length <= 12,
      hasUpper: RegExp(r'[A-Z]').hasMatch(value),
      hasLower: RegExp(r'[a-z]').hasMatch(value),
      hasNumber: RegExp(r'[0-9]').hasMatch(value),
      hasSpecial: RegExp(r'[@#$%^&+=!._\-*]').hasMatch(value),
      noSpaces: !RegExp(r'\s').hasMatch(value),
    );
  }

  static String? validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El correo electrónico es obligatorio';
    if (RegExp(r'\s').hasMatch(v)) {
      return 'El correo electrónico no puede contener espacios';
    }
    if (!_emailFormatRegex.hasMatch(v)) {
      return 'Formato de correo electrónico inválido';
    }
    if (!_emailRegex.hasMatch(v)) {
      return 'Solo se permiten correos Gmail, Hotmail u Outlook terminados en .com, .mx o .com.mx';
    }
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
    if (v.trim().isEmpty) return 'La contraseña es obligatoria';
    if (RegExp(r'\s').hasMatch(v)) {
      return 'La contraseña no puede contener espacios';
    }
    if (v.length < 8 || v.length > 12) {
      return 'La contraseña debe tener entre 8 y 12 caracteres';
    }
    if (!_passwordStrengthRegex.hasMatch(v)) {
      return 'Debe incluir mayúscula, minúscula, número y carácter especial (@#\$%^&+=!._-*)';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String original) {
    final v = value ?? '';
    if (v.trim().isEmpty) return 'Confirma tu contraseña';
    if (RegExp(r'\s').hasMatch(v)) {
      return 'La contraseña no puede contener espacios';
    }
    if (v != original.trim()) return 'Las contraseñas no coinciden';
    return null;
  }

  static String? validateLettersOnlyText(
    String? value,
    String label, {
    int min = 2,
    int max = 50,
    bool required = true,
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return required ? '$label es obligatorio' : null;
    }
    if (RegExp(r'\s{2,}').hasMatch(v)) {
      return '$label no permite espacios dobles';
    }
    if (_hasDigitsRegex.hasMatch(v)) {
      return '$label no puede contener números';
    }
    if (!_lettersOnlyRegex.hasMatch(v)) {
      return '$label solo permite letras y espacios';
    }
    if (v.length < min || v.length > max) {
      return '$label debe tener entre $min y $max caracteres';
    }
    return null;
  }

  static String? validateRequiredText(
    String? value,
    String label, {
    int min = 2,
    int max = 50,
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$label es obligatorio';
    if (RegExp(r'\s{2,}').hasMatch(v)) {
      return '$label no permite espacios dobles';
    }
    if (v.length < min || v.length > max) {
      return '$label debe tener entre $min y $max caracteres';
    }
    return null;
  }

  static String? validateOptionalText(
    String? value,
    String label, {
    int max = 50,
  }) {
    final v = value?.trim() ?? '';
    if (RegExp(r'\s{2,}').hasMatch(v)) {
      return '$label no permite espacios dobles';
    }
    if (v.length > max) {
      return '$label no puede exceder $max caracteres';
    }
    return null;
  }

  static bool isValidYyMmDd(String yymmdd) {
    if (!RegExp(r'^\d{6}$').hasMatch(yymmdd)) return false;
    final yy = int.parse(yymmdd.substring(0, 2));
    final mm = int.parse(yymmdd.substring(2, 4));
    final dd = int.parse(yymmdd.substring(4, 6));
    if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return false;
    final fullYear = 2000 + yy;
    final d = DateTime(fullYear, mm, dd);
    return d.year == fullYear && d.month == mm && d.day == dd;
  }

  static String? birthDateToYyMmDd(DateTime? date) {
    if (date == null) return null;
    final yy = (date.year % 100).toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    return '$yy$mm$dd';
  }

  static bool isRepeatedDigitsPhone(String phone) =>
      _repeatedDigitsPhoneRegex.hasMatch(phone.trim());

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
    if (age < 18) return 'Debes ser mayor de 18 años';
    if (age > 100) {
      return 'Ingresa una fecha de nacimiento real (edad máxima 100 años)';
    }
    return null;
  }

  static String? validateCurp(
    String? value, {
    DateTime? birthDate,
    String? sexo,
  }) {
    final v = value?.trim().toUpperCase() ?? '';
    if (v.isEmpty) return 'La CURP es obligatoria';
    if (v.length != 18) return 'La CURP debe contener exactamente 18 caracteres';
    if (!_curpRegex.hasMatch(v) || !isValidYyMmDd(v.substring(4, 10))) {
      return 'Formato de CURP inválido (verifica fecha y entidad RENAPO)';
    }
    final expectedDate = birthDateToYyMmDd(birthDate);
    if (expectedDate != null && v.substring(4, 10) != expectedDate) {
      return 'La fecha de la CURP no coincide con tu fecha de nacimiento';
    }
    final sexUpper = sexo?.trim().toUpperCase();
    final expectedSex = sexUpper == 'MASCULINO'
        ? 'H'
        : (sexUpper == 'FEMENINO' ? 'M' : null);
    if (expectedSex != null && v[10] != expectedSex) {
      return 'El sexo en la CURP ($expectedSex) no coincide con el seleccionado';
    }
    return null;
  }

  static String? validateRfc(
    String? value, {
    DateTime? birthDate,
  }) {
    final v = value?.trim().toUpperCase() ?? '';
    if (v.isEmpty) return 'El RFC es obligatorio';
    if (v.length < 12 || v.length > 13) {
      return 'El RFC debe contener 12 o 13 caracteres';
    }
    final datePart = v.length == 13 ? v.substring(4, 10) : v.substring(3, 9);
    if (!_rfcRegex.hasMatch(v) || !isValidYyMmDd(datePart)) {
      return 'Formato de RFC inválido (verifica fecha y homoclave SAT)';
    }
    final expectedDate = birthDateToYyMmDd(birthDate);
    if (expectedDate != null && v.length == 13 && datePart != expectedDate) {
      return 'La fecha del RFC no coincide con tu fecha de nacimiento';
    }
    return null;
  }

  static String? validatePhone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El teléfono móvil es obligatorio';
    if (!_digitsOnlyRegex.hasMatch(v) || v.length != 10) {
      return 'El teléfono debe contener exactamente 10 dígitos';
    }
    if (!_phone10Regex.hasMatch(v)) {
      return 'El teléfono no puede iniciar con 0';
    }
    if (_repeatedDigitsPhoneRegex.hasMatch(v)) {
      return 'Ingresa un teléfono móvil real (no dígitos repetidos)';
    }
    return null;
  }

  static String? validateExteriorNumber(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El número exterior es obligatorio';
    if (!_digitsOnlyRegex.hasMatch(v)) {
      return 'El número exterior solo permite dígitos (sin letras)';
    }
    if (v.length > 10) return 'El número exterior no puede exceder 10 dígitos';
    return null;
  }

  static String? validateInteriorNumber(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    if (!_digitsOnlyRegex.hasMatch(v)) {
      return 'El número interior solo permite dígitos (sin letras)';
    }
    if (v.length > 10) return 'El número interior no puede exceder 10 dígitos';
    return null;
  }

  static String? validatePostalCode(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El código postal es obligatorio';
    if (!_cp5Regex.hasMatch(v)) {
      return 'El código postal debe tener exactamente 5 dígitos';
    }
    final cp = int.tryParse(v);
    if (cp == null || cp < 1000 || cp > 99999) {
      return 'El código postal debe estar entre 01000 y 99999';
    }
    return null;
  }

  static String? validateAddressText(
    String? value,
    String label, {
    int min = 2,
    int max = 100,
  }) =>
      validateRequiredText(value, label, min: min, max: max);

  static String? validateMonthlyIncome(
    String? value, {
    bool required = false,
    bool requiredField = false,
  }) {
    final isRequired = required || requiredField;
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return isRequired ? 'El ingreso mensual es obligatorio' : null;
    }
    if (!_amountFormatRegex.hasMatch(v)) {
      return 'Ingresa un monto numérico válido (máx. 2 decimales)';
    }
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

  static String? validateConfirmPin4(String? value, String original) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Confirma tu nuevo NIP';
    if (v != original.trim()) return 'Los NIP no coinciden';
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
    if (!_digitsOnlyRegex.hasMatch(v)) {
      return 'Solo admite números (sin letras ni espacios)';
    }
    if (!isReferencePayment && !isOpenAmount && !RegExp(r'^\d{10}$').hasMatch(v)) {
      return 'El teléfono debe contener exactamente 10 dígitos';
    }
    if (!_referenceRegex.hasMatch(v)) {
      return 'La referencia debe tener máximo 10 dígitos numéricos';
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
    if (parsed == null ||
        parsed < AppConfig.minOpenAmount ||
        parsed > AppConfig.maxOpenAmount) {
      return 'El monto debe estar entre \$${AppConfig.minOpenAmount.toStringAsFixed(2)} y \$${AppConfig.maxOpenAmount.toStringAsFixed(2)}';
    }
    return null;
  }

  static String? validateAuthorizationPinOrPassword(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'El NIP transaccional es obligatorio';
    if (!_pin4Regex.hasMatch(v)) {
      return 'El NIP transaccional debe tener exactamente 4 dígitos numéricos';
    }
    return null;
  }

  static bool isValidUuid(String value) => _uuidRegex.hasMatch(value);

  /// Detects the mobile keyboard "double-space to period" shortcut where a
  /// space is replaced by `". "` (e.g. `"Cynthia "` -> `"Cynthia. "`) or `"."`.
  static bool isDoubleSpacePeriod(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cursor = newValue.selection.end;

    // Pattern 1: "Word " -> "Word. " (length increased by 1)
    if (newValue.text.length == oldValue.text.length + 1) {
      if (cursor >= 2 &&
          cursor <= newValue.text.length &&
          newValue.text.substring(cursor - 2, cursor) == '. ') {
        final reverted =
            '${newValue.text.substring(0, cursor - 2)} ${newValue.text.substring(cursor)}';
        if (reverted == oldValue.text) return true;
      }
      if (oldValue.text.endsWith(' ') &&
          newValue.text.endsWith('. ') &&
          newValue.text.substring(0, newValue.text.length - 2) ==
              oldValue.text.substring(0, oldValue.text.length - 1)) {
        return true;
      }
    }

    // Pattern 2: "Word " -> "Word." (space replaced directly with '.')
    if (newValue.text.length == oldValue.text.length &&
        cursor >= 1 &&
        cursor <= newValue.text.length &&
        newValue.text[cursor - 1] == '.' &&
        oldValue.text[cursor - 1] == ' ') {
      final reverted =
          '${newValue.text.substring(0, cursor - 1)} ${newValue.text.substring(cursor)}';
      if (reverted == oldValue.text) return true;
    }

    return false;
  }

  /// Detects typing a second consecutive space character.
  static bool hasInsertedDoubleSpace(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length != oldValue.text.length + 1) return false;
    return RegExp(r'[ \t]{2,}').hasMatch(newValue.text);
  }
}

class TitleCaseTextInputFormatter extends TextInputFormatter {
  TitleCaseTextInputFormatter({this.allowNumbers = false, bool? allowDigits})
      : _allowDigits = allowDigits ?? allowNumbers;

  final bool allowNumbers;
  final bool _allowDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (BackendValidators.isDoubleSpacePeriod(oldValue, newValue) ||
        BackendValidators.hasInsertedDoubleSpace(oldValue, newValue)) {
      return TextEditingValue(
        text: oldValue.text,
        selection: TextSelection.collapsed(
          offset: oldValue.selection.end.clamp(0, oldValue.text.length),
        ),
      );
    }

    var text = newValue.text;
    if (!_allowDigits) {
      text = text.replaceAll(RegExp(r"[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ'\-\s]"), '');
    }
    final formatted = BackendValidators.toTitleCaseLive(text);
    final diff = formatted.length - newValue.text.length;
    final nextOffset = (newValue.selection.end + diff).clamp(0, formatted.length);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: nextOffset),
    );
  }
}

typedef UpperCaseAlphanumericFormatter = UpperCaseTextInputFormatter;

class UpperCaseTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final upper = newValue.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9Ñ&]'), '');
    final diff = upper.length - newValue.text.length;
    final nextOffset = (newValue.selection.end + diff).clamp(0, upper.length);
    return TextEditingValue(
      text: upper,
      selection: TextSelection.collapsed(offset: nextOffset),
    );
  }
}

class DecimalAmountInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(',', '.');
    if (text.isEmpty) return newValue.copyWith(text: '');
    if (RegExp(r'^\d{0,8}(\.\d{0,2})?$').hasMatch(text)) {
      return newValue.copyWith(
        text: text,
        selection: TextSelection.collapsed(
          offset: newValue.selection.end.clamp(0, text.length),
        ),
      );
    }
    return oldValue;
  }
}

/// Strips all whitespace characters (spaces, tabs, newlines) on input/paste
/// and prevents mobile double-space-to-period insertions.
class NoSpacesInputFormatter extends TextInputFormatter {
  const NoSpacesInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (BackendValidators.isDoubleSpacePeriod(oldValue, newValue)) {
      return TextEditingValue(
        text: oldValue.text,
        selection: TextSelection.collapsed(
          offset: oldValue.selection.end.clamp(0, oldValue.text.length),
        ),
      );
    }
    final sanitized = newValue.text.replaceAll(RegExp(r'\s+'), '');
    if (sanitized == newValue.text) {
      return newValue;
    }
    final diff = newValue.text.length - sanitized.length;
    final nextOffset = (newValue.selection.end - diff).clamp(0, sanitized.length);
    return TextEditingValue(
      text: sanitized,
      selection: TextSelection.collapsed(offset: nextOffset),
    );
  }
}

/// Prevents leading whitespace (so whitespace-only values cannot be entered),
/// blocks double spaces and mobile keyboard double-space-to-period shortcuts,
/// and collapses repeated spaces while allowing natural multi-word typing.
class NoLeadingWhitespaceInputFormatter extends TextInputFormatter {
  const NoLeadingWhitespaceInputFormatter({this.collapseSpaces = true});

  final bool collapseSpaces;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (BackendValidators.isDoubleSpacePeriod(oldValue, newValue) ||
        BackendValidators.hasInsertedDoubleSpace(oldValue, newValue)) {
      return TextEditingValue(
        text: oldValue.text,
        selection: TextSelection.collapsed(
          offset: oldValue.selection.end.clamp(0, oldValue.text.length),
        ),
      );
    }
    var sanitized = newValue.text.replaceFirst(RegExp(r'^\s+'), '');
    if (collapseSpaces) {
      sanitized = sanitized.replaceAll(RegExp(r'[ \t]{2,}'), ' ');
    }
    if (sanitized == newValue.text) {
      return newValue;
    }
    final diff = newValue.text.length - sanitized.length;
    final nextOffset = (newValue.selection.end - diff).clamp(0, sanitized.length);
    return TextEditingValue(
      text: sanitized,
      selection: TextSelection.collapsed(offset: nextOffset),
    );
  }
}
