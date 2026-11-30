import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_mobile/core/errors/app_exception.dart';
import 'package:gestopago_mobile/features/accounts/data/account_repository.dart';
import 'package:gestopago_mobile/features/accounts/presentation/cubit/account_cubit.dart';
import 'package:gestopago_mobile/features/auth/domain/entities/auth_entities.dart';
import 'package:gestopago_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:gestopago_mobile/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gestopago_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:gestopago_mobile/features/history/data/history_repository_impl.dart';
import 'package:gestopago_mobile/features/history/presentation/cubit/history_cubit.dart';
import 'package:gestopago_mobile/features/history/presentation/screens/history_screen.dart';
import 'package:gestopago_mobile/features/purchases/data/purchase_repository_impl.dart';
import 'package:gestopago_mobile/features/purchases/domain/entities/purchase_entities.dart';
import 'package:gestopago_mobile/features/purchases/presentation/cubit/purchase_cubit.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}
class _MockAccountRepository extends Mock implements AccountRepository {}
class _MockHistoryRepository extends Mock implements HistoryRepository {}
class _MockPurchaseRepository extends Mock implements PurchaseRepository {}

void main() {
  group('AuthCubit — monitoreo automático de sesión', () {
    test('cierra sesión automáticamente si el servidor invalida el token (login en web)',
        () async {
      final repo = _MockAuthRepository();
      var pollCount = 0;

      when(() => repo.verifyCurrentSession()).thenAnswer((_) async {
        pollCount++;
        if (pollCount == 1) {
          return const AuthSession(email: 'ana@correo.com', token: 'jwt-mobile');
        }
        if (pollCount == 2) {
          throw const NetworkException('Microcorte de red');
        }
        throw const SessionExpiredException(
          'Tu sesión ha sido cerrada porque se inició sesión en otro dispositivo',
        );
      });

      final cubit = AuthCubit(
        loginUseCase: LoginUseCase(repo),
        validate2faUseCase: Validate2faUseCase(repo),
        resendOtpUseCase: ResendOtpUseCase(repo),
        verifySessionUseCase: VerifySessionUseCase(repo),
        logoutUseCase: LogoutUseCase(repo),
        registerUseCase: RegisterUseCase(repo),
        requestPinOtpUseCase: RequestPinOtpUseCase(repo),
        changePinUseCase: ChangePinUseCase(repo),
        sessionPollInterval: const Duration(milliseconds: 40),
      );

      await cubit.checkSession();
      expect(cubit.state.status, AuthStatus.authenticated);

      // Wait for transient error poll + session expired poll.
      await Future<void>.delayed(const Duration(milliseconds: 160));

      expect(cubit.state.status, AuthStatus.unauthenticated);
      expect(cubit.state.errorMessage, contains('otro dispositivo'));
      await cubit.close();
    });
  });

  group('HistoryScreen — protección contra múltiples clics en detalle', () {
    testWidgets('múltiples taps rápidos solo cargan y abren un único comprobante',
        (tester) async {
      final accountRepo = _MockAccountRepository();
      final historyRepo = _MockHistoryRepository();
      final purchaseRepo = _MockPurchaseRepository();

      when(() => accountRepo.getMyAccounts()).thenAnswer(
        (_) async => const [
          BankAccount(
            id: 1,
            numeroCuenta: '0000000001',
            saldo: 500.0,
            estatus: 'ACTIVA',
          ),
        ],
      );

      when(() => historyRepo.getSuccessfulHistory(
            numeroCuenta: '0000000001',
            page: 0,
            limit: 20,
            soloExitosas: false,
          )).thenAnswer(
        (_) async => [
          HistoryItem(
            folioTransaccion: 101,
            upc: '750123456789',
            producto: 'Telcel Recarga 100',
            monto: 100.0,
            estatus: 'EXITOSA',
            fecha: DateTime(2026, 11, 30, 12, 0),
          ),
        ],
      );

      final ticketCompleter = Completer<TransactionTicket>();
      var getTicketCalls = 0;
      when(() => purchaseRepo.getTicket(101)).thenAnswer((_) {
        getTicketCalls++;
        return ticketCompleter.future;
      });

      final accountCubit = AccountCubit(accountRepo);
      final historyCubit = HistoryCubit(GetHistoryUseCase(historyRepo));
      final purchaseCubit = PurchaseCubit(
        executePurchaseUseCase: ExecutePurchaseUseCase(purchaseRepo),
        getTicketUseCase: GetTicketUseCase(purchaseRepo),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: accountCubit),
              BlocProvider.value(value: historyCubit),
              BlocProvider.value(value: purchaseCubit),
            ],
            child: const Scaffold(body: HistoryScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardFinder = find.text('Telcel Recarga 100');
      expect(cardFinder, findsOneWidget);

      // Tap multiple times rapidly while the network ticket call is still pending.
      await tester.tap(cardFinder);
      await tester.pump();
      await tester.tap(cardFinder, warnIfMissed: false);
      await tester.pump();
      await tester.tap(cardFinder, warnIfMissed: false);
      await tester.pump();

      expect(getTicketCalls, 1);

      ticketCompleter.complete(
        TransactionTicket(
          titulo: 'Comprobante Oficial',
          folio: 101,
          upc: '750123456789',
          servicio: 'TELCEL',
          producto: 'Telcel Recarga 100',
          referenciaOTelefono: '5512345678',
          monto: 100.0,
          numeroCuenta: '0000000001',
          fechaOperacion: DateTime(2026, 11, 30, 12, 0),
          estatus: 'EXITOSA',
          emisor: 'GestoPago Banco Digital',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cerrar comprobante'), findsOneWidget);

      // Close modal and verify user can open it cleanly again afterwards.
      await tester.tap(find.text('Cerrar comprobante'));
      await tester.pumpAndSettle();
      expect(find.text('Cerrar comprobante'), findsNothing);

      await accountCubit.close();
      await historyCubit.close();
      await purchaseCubit.close();
    });
  });
}
