import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_mobile/core/validators/backend_validators.dart';

void main() {
  group('BackendValidators — 1:1 parity with Spring Boot backend & web', () {
    test('toTitleCase formats names and addresses keeping lowercase particles', () {
      expect(
        BackendValidators.toTitleCase('  maría   de los ángeles  '),
        'María de los Ángeles',
      );
      expect(
        BackendValidators.toTitleCase('ciudad de méxico'),
        'Ciudad de México',
      );
    });

    test('letters-only validation rejects digits in names and occupation', () {
      expect(
        BackendValidators.validateLettersOnlyText('María Fernanda', 'Nombre(s)'),
        isNull,
      );
      expect(
        BackendValidators.validateLettersOnlyText('Maria123', 'Nombre(s)'),
        isNotNull,
      );
    });

    test('exterior and interior numbers only accept digits without letters', () {
      expect(BackendValidators.validateExteriorNumber('124'), isNull);
      expect(BackendValidators.validateExteriorNumber('124A'), isNotNull);
      expect(BackendValidators.validateInteriorNumber(''), isNull);
      expect(BackendValidators.validateInteriorNumber('302'), isNull);
      expect(BackendValidators.validateInteriorNumber('B2'), isNotNull);
    });

    test('email validation accepts only gmail/hotmail/outlook ending in .com, .mx, or .com.mx', () {
      expect(BackendValidators.validateEmail('ana@gmail.com'), isNull);
      expect(BackendValidators.validateEmail('ana@hotmail.com'), isNull);
      expect(BackendValidators.validateEmail('ana@outlook.com'), isNull);
      expect(BackendValidators.validateEmail('ana@hotmail.mx'), isNull);
      expect(BackendValidators.validateEmail('ana@outlook.com.mx'), isNull);
      expect(BackendValidators.validateEmail('ANA@GMAIL.MX'), isNull);

      expect(BackendValidators.validateEmail(''), isNotNull);
      expect(BackendValidators.validateEmail('no-es-correo'), isNotNull);
      expect(BackendValidators.validateEmail('ana @gmail.com'), isNotNull);
      expect(BackendValidators.validateEmail('ana@gmail.commm'), isNotNull);
      expect(BackendValidators.validateEmail('ana@hotmail.comm'), isNotNull);
      expect(BackendValidators.validateEmail('ana@outlook.es'), isNotNull);
      expect(BackendValidators.validateEmail('ana@yahoo.com'), isNotNull);
      expect(BackendValidators.validateEmail('ana@correo.com'), isNotNull);
    });

    test('register password enforces 8-12 chars with upper, lower, digit, special', () {
      expect(BackendValidators.validateRegisterPassword('Abcd123!'), isNull);
      expect(BackendValidators.validateRegisterPassword('Ab1!'), isNotNull);
      expect(BackendValidators.validateRegisterPassword('Abcdefghijk1!'), isNotNull);
      expect(BackendValidators.validateRegisterPassword('abcdefgh1!'), isNotNull);
      expect(BackendValidators.validateRegisterPassword('Abcdefgh12'), isNotNull);

      final checklist = BackendValidators.evaluatePasswordChecklist('Abcd123!');
      expect(checklist.allMet, isTrue);
    });

    test('CURP, RFC, phone, CP, PIN, OTP match exact backend regex/length rules', () {
      expect(BackendValidators.validateCurp('GACR990101HDFRRL01'), isNull);
      expect(BackendValidators.validateCurp('SHORT'), isNotNull);
      expect(BackendValidators.validateCurp('ABCD990101HDFRRL01'), isNotNull);

      expect(BackendValidators.validateRfc('ABC990101XX1'), isNull);
      expect(BackendValidators.validateRfc('GACR990101XX1'), isNull);
      expect(BackendValidators.validateRfc('12345'), isNotNull);

      expect(BackendValidators.validatePhone('5512345678'), isNull);
      expect(BackendValidators.validatePhone('0512345678'), isNotNull);
      expect(BackendValidators.validatePhone('55123'), isNotNull);

      expect(BackendValidators.validatePostalCode('06600'), isNull);
      expect(BackendValidators.validatePostalCode('999'), isNotNull);

      expect(BackendValidators.validatePin4('4321'), isNull);
      expect(BackendValidators.validatePin4('123'), isNotNull);

      expect(BackendValidators.validateOtp('123456'), isNull);
      expect(BackendValidators.validateOtp('12ab56'), isNotNull);
    });

    test('birth date requires age >= 18 and not future', () {
      final now = DateTime.now();
      expect(
        BackendValidators.validateBirthDate(
          DateTime(now.year - 20, now.month, now.day),
        ),
        isNull,
      );
      expect(
        BackendValidators.validateBirthDate(
          DateTime(now.year - 16, now.month, now.day),
        ),
        isNotNull,
      );
      expect(
        BackendValidators.validateBirthDate(now.add(const Duration(days: 5))),
        isNotNull,
      );
    });

    test('open amount enforces 1.00..10000.00 and max 2 decimals', () {
      expect(BackendValidators.validateOpenAmount('1.00'), isNull);
      expect(BackendValidators.validateOpenAmount('250.50'), isNull);
      expect(BackendValidators.validateOpenAmount('10000.00'), isNull);
      expect(BackendValidators.validateOpenAmount('0.50'), isNotNull);
      expect(BackendValidators.validateOpenAmount('10000.01'), isNotNull);
      expect(BackendValidators.validateOpenAmount('25.555'), isNotNull);
    });

    test('target validation enforces numeric-only up to 10 digits for references and 10 digits for recharges',
        () {
      expect(
        BackendValidators.validateTargetReferenceOrPhone(
          value: '5512345678',
          isReferencePayment: false,
          isOpenAmount: false,
        ),
        isNull,
      );
      expect(
        BackendValidators.validateTargetReferenceOrPhone(
          value: 'REF123',
          isReferencePayment: false,
          isOpenAmount: false,
        ),
        isNotNull,
      );
      expect(
        BackendValidators.validateTargetReferenceOrPhone(
          value: '1234567890',
          isReferencePayment: true,
          isOpenAmount: false,
        ),
        isNull,
      );
      expect(
        BackendValidators.validateTargetReferenceOrPhone(
          value: 'REF123ABC',
          isReferencePayment: true,
          isOpenAmount: false,
        ),
        isNotNull,
      );
      expect(
        BackendValidators.validateTargetReferenceOrPhone(
          value: '12345678901',
          isReferencePayment: true,
          isOpenAmount: false,
        ),
        isNotNull,
      );
    });

    test('rejects whitespace-only inputs and strips spaces in input formatters', () {
      expect(BackendValidators.validateEmail('   '), isNotNull);
      expect(BackendValidators.validateLoginPassword('   '), isNotNull);
      expect(BackendValidators.validateRegisterPassword('        '), isNotNull);
      expect(BackendValidators.validateRegisterPassword('Abcd 12!'), isNotNull);
      expect(BackendValidators.validateConfirmPassword('   ', 'Abcd123!'), isNotNull);
      expect(BackendValidators.validateRequiredText('   ', 'Calle'), isNotNull);
      expect(BackendValidators.validateLettersOnlyText('   ', 'Nombre(s)'), isNotNull);
      expect(BackendValidators.validateAuthorizationPinOrPassword('   '), isNotNull);

      const noSpaces = NoSpacesInputFormatter();
      final emailFormatted = noSpaces.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '  ana @correo.com  ',
          selection: TextSelection.collapsed(offset: 19),
        ),
      );
      expect(emailFormatted.text, 'ana@correo.com');

      const noLeading = NoLeadingWhitespaceInputFormatter();
      final onlySpaces = noLeading.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '     ',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      expect(onlySpaces.text, '');

      final multiWord = noLeading.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '   Telcel   100 ',
          selection: TextSelection.collapsed(offset: 16),
        ),
      );
      expect(multiWord.text, 'Telcel 100 ');
    });

    test('blocks double spaces and mobile double-space-to-period shortcut in all fields', () {
      // Validators reject double spaces
      expect(
        BackendValidators.validateLettersOnlyText('Cynthia  Janeth', 'Nombre(s)'),
        isNotNull,
      );
      expect(
        BackendValidators.validateRequiredText('Av  Reforma', 'Calle'),
        isNotNull,
      );
      expect(
        BackendValidators.validateOptionalText('Zona  Centro', 'Localidad'),
        isNotNull,
      );

      // TitleCaseTextInputFormatter (letters-only: Nombre, Apellidos, etc.)
      final nameFormatter = TitleCaseTextInputFormatter(allowNumbers: false);
      const oldName = TextEditingValue(
        text: 'Cynthia ',
        selection: TextSelection.collapsed(offset: 8),
      );
      // Case 1: GBoard double-space period "Cynthia " -> "Cynthia. "
      final gboardPeriodSpace = nameFormatter.formatEditUpdate(
        oldName,
        const TextEditingValue(
          text: 'Cynthia. ',
          selection: TextSelection.collapsed(offset: 9),
        ),
      );
      expect(gboardPeriodSpace.text, 'Cynthia ');

      // Case 2: Keyboard replaces space directly with "." ("Cynthia " -> "Cynthia.")
      final gboardPeriodOnly = nameFormatter.formatEditUpdate(
        oldName,
        const TextEditingValue(
          text: 'Cynthia.',
          selection: TextSelection.collapsed(offset: 8),
        ),
      );
      expect(gboardPeriodOnly.text, 'Cynthia ');

      // Case 3: Direct double space ("Cynthia " -> "Cynthia  ")
      final doubleSpace = nameFormatter.formatEditUpdate(
        oldName,
        const TextEditingValue(
          text: 'Cynthia  ',
          selection: TextSelection.collapsed(offset: 9),
        ),
      );
      expect(doubleSpace.text, 'Cynthia ');

      // TitleCaseTextInputFormatter (address with numbers: Calle/Colonia)
      final addressFormatter = TitleCaseTextInputFormatter(allowNumbers: true);
      const oldStreet = TextEditingValue(
        text: 'Reforma ',
        selection: TextSelection.collapsed(offset: 8),
      );
      final streetDoubleSpacePeriod = addressFormatter.formatEditUpdate(
        oldStreet,
        const TextEditingValue(
          text: 'Reforma. ',
          selection: TextSelection.collapsed(offset: 9),
        ),
      );
      expect(streetDoubleSpacePeriod.text, 'Reforma ');

      // Intentional period ("Av." + " ") is still allowed in address fields
      const oldAvDot = TextEditingValue(
        text: 'Av.',
        selection: TextSelection.collapsed(offset: 3),
      );
      final intentionalPeriodSpace = addressFormatter.formatEditUpdate(
        oldAvDot,
        const TextEditingValue(
          text: 'Av. ',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );
      expect(intentionalPeriodSpace.text, 'Av. ');

      // NoLeadingWhitespaceInputFormatter (search fields)
      const searchFormatter = NoLeadingWhitespaceInputFormatter();
      const oldSearch = TextEditingValue(
        text: 'Telcel ',
        selection: TextSelection.collapsed(offset: 7),
      );
      final searchDoubleSpacePeriod = searchFormatter.formatEditUpdate(
        oldSearch,
        const TextEditingValue(
          text: 'Telcel. ',
          selection: TextSelection.collapsed(offset: 8),
        ),
      );
      expect(searchDoubleSpacePeriod.text, 'Telcel ');

      final searchDoubleSpace = searchFormatter.formatEditUpdate(
        oldSearch,
        const TextEditingValue(
          text: 'Telcel  ',
          selection: TextSelection.collapsed(offset: 8),
        ),
      );
      expect(searchDoubleSpace.text, 'Telcel ');
    });
  });
}
