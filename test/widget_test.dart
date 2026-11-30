import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_mobile/app.dart';
import 'package:gestopago_mobile/core/theme/theme_cubit.dart';
import 'package:gestopago_mobile/features/auth/domain/entities/auth_entities.dart';
import 'package:gestopago_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:gestopago_mobile/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gestopago_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  testWidgets('LoginScreen valida correo y contraseña antes de llamar al backend',
      (tester) async {
    final repo = MockAuthRepository();
    final authCubit = AuthCubit(
      loginUseCase: LoginUseCase(repo),
      validate2faUseCase: Validate2faUseCase(repo),
      resendOtpUseCase: ResendOtpUseCase(repo),
      verifySessionUseCase: VerifySessionUseCase(repo),
      logoutUseCase: LogoutUseCase(repo),
      registerUseCase: RegisterUseCase(repo),
      requestPinOtpUseCase: RequestPinOtpUseCase(repo),
      changePinUseCase: ChangePinUseCase(repo),
    );
    final themeCubit = ThemeCubit();

    await tester.pumpWidget(
      GestoPagoApp(
        authCubitOverride: authCubit,
        themeCubitOverride: themeCubit,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GestoPago Banco Digital'), findsOneWidget);

    final submitFinder = find.byKey(const Key('login_submit_button'));
    await tester.ensureVisible(submitFinder);
    await tester.tap(submitFinder);
    await tester.pumpAndSettle();

    expect(find.text('El correo electrónico es obligatorio'), findsOneWidget);
    expect(find.text('La contraseña es obligatoria'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'ana@correo.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'Secreta1!',
    );

    when(() => repo.login(email: 'ana@correo.com', password: 'Secreta1!'))
        .thenAnswer(
      (_) async => const LoginChallenge(
        email: 'ana@correo.com',
        preAuthToken: 'pre-token',
        message: '2FA requerido',
        firstTime2fa: false,
        activeSessionElsewhere: false,
        maskedEmail: 'an•••••@correo.com',
      ),
    );

    await tester.ensureVisible(submitFinder);
    await tester.tap(submitFinder);
    await tester.pumpAndSettle();

    expect(find.text('Verificación 2FA'), findsOneWidget);
    await authCubit.close();
    await themeCubit.close();
  });
}
