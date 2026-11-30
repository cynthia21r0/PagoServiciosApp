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

    test('email validation accepts valid emails and rejects invalid ones', () {
      expect(BackendValidators.validateEmail('ana@correo.com'), isNull);
      expect(BackendValidators.validateEmail(''), isNotNull);
      expect(BackendValidators.validateEmail('no-es-correo'), isNotNull);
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

    test('target validation distinguishes 10-digit recharge vs alphanumeric reference',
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
          value: 'REF123ABC',
          isReferencePayment: true,
          isOpenAmount: false,
        ),
        isNull,
      );
    });
  });
}
