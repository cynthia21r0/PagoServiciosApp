import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_mobile/core/errors/app_exception.dart';
import 'package:gestopago_mobile/core/validators/backend_validators.dart';
import 'package:gestopago_mobile/features/auth/domain/entities/auth_entities.dart';
import 'package:gestopago_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:gestopago_mobile/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gestopago_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:gestopago_mobile/features/catalog/domain/entities/catalog_product.dart';
import 'package:gestopago_mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:gestopago_mobile/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:gestopago_mobile/features/history/data/history_repository_impl.dart';
import 'package:gestopago_mobile/features/history/presentation/cubit/history_cubit.dart';
import 'package:gestopago_mobile/features/purchases/data/purchase_repository_impl.dart';
import 'package:gestopago_mobile/features/purchases/domain/entities/purchase_entities.dart';
import 'package:gestopago_mobile/features/purchases/presentation/cubit/purchase_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockPurchaseRepository extends Mock implements PurchaseRepository {}
class MockCatalogRepository extends Mock implements CatalogRepository {}
class MockAuthRepository extends Mock implements AuthRepository {}
class MockHistoryRepository extends Mock implements HistoryRepository {}

class FakePurchaseRequest extends Fake implements PurchaseRequest {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakePurchaseRequest());
  });

  group('PurchaseCubit — idempotencia, timeout y 5 estados', () {
    late MockPurchaseRepository repo;
    late PurchaseCubit cubit;

    setUp(() {
      repo = MockPurchaseRepository();
      cubit = PurchaseCubit(
        executePurchaseUseCase: ExecutePurchaseUseCase(repo),
        getTicketUseCase: GetTicketUseCase(repo),
      );
    });

    tearDown(() => cubit.close());

    test('genera UUID v4 y reutiliza exactamente la misma clave tras un timeout',
        () async {
      final initialKey = cubit.state.idempotencyKey;
      expect(BackendValidators.isValidUuid(initialKey), isTrue);

      when(() => repo.executePurchase(any()))
          .thenThrow(const RequestTimeoutException('Timeout'));

      await cubit.submitPurchase(
        numeroCuenta: '0000000001',
        idProducto: '582',
        idServicio: '133',
        telefonoOreferencia: '5512345678',
        passwordOPin: '1234',
      );

      expect(cubit.state.outcomeType, TransactionOutcomeType.timeout);
      expect(cubit.state.canVerifyStatus, isTrue);

      when(() => repo.executePurchase(any())).thenAnswer(
        (_) async => PurchaseResponse(
          folioTransaccion: 42,
          numeroCuenta: '0000000001',
          claveIdempotencia: initialKey,
          upc: '123456789012',
          numAutorizacion: 'AUTH99',
          producto: 'TELCEL 100',
          monto: 100.0,
          nuevoSaldo: 400.0,
          estatus: 'EXITOSA',
          mensaje: 'Compra aprobada',
        ),
      );

      await cubit.verifyRealStatus();

      final captured = verify(() => repo.executePurchase(captureAny())).captured;
      expect(captured.length, 2);
      final req1 = captured[0] as PurchaseRequest;
      final req2 = captured[1] as PurchaseRequest;
      expect(req1.claveIdempotencia, initialKey);
      expect(req2.claveIdempotencia, initialKey);
      expect(cubit.state.outcomeType, TransactionOutcomeType.success);
    });

    test('distingue rechazo (422), pendiente (202) y error de comunicacion (503)',
        () async {
      when(() => repo.executePurchase(any())).thenThrow(
        const ProviderRejectedException('Rechazada', providerCode: '82'),
      );
      await cubit.submitPurchase(
        numeroCuenta: '0000000001',
        idProducto: '582',
        idServicio: '133',
        telefonoOreferencia: '5512345678',
        passwordOPin: '1234',
      );
      expect(cubit.state.outcomeType, TransactionOutcomeType.rejected);
      expect(cubit.state.providerCode, '82');

      when(() => repo.executePurchase(any()))
          .thenThrow(const ProviderUnavailableException('Sin conexion'));
      await cubit.submitPurchase(
        numeroCuenta: '0000000001',
        idProducto: '582',
        idServicio: '133',
        telefonoOreferencia: '5512345678',
        passwordOPin: '1234',
      );
      expect(cubit.state.outcomeType, TransactionOutcomeType.communicationError);

      when(() => repo.executePurchase(any())).thenAnswer(
        (_) async => PurchaseResponse(
          folioTransaccion: 7,
          numeroCuenta: '0000000001',
          claveIdempotencia: cubit.state.idempotencyKey,
          upc: '123456789012',
          producto: 'TELCEL 100',
          monto: 100.0,
          estatus: 'PENDIENTE_CONCILIACION',
          mensaje: 'En conciliacion',
        ),
      );
      await cubit.submitPurchase(
        numeroCuenta: '0000000001',
        idProducto: '582',
        idServicio: '133',
        telefonoOreferencia: '5512345678',
        passwordOPin: '1234',
      );
      expect(cubit.state.outcomeType, TransactionOutcomeType.pending);
    });
  });

  group('AuthCubit — sesion unica con confirmacion 409', () {
    late MockAuthRepository repo;
    late AuthCubit cubit;

    setUp(() {
      repo = MockAuthRepository();
      cubit = AuthCubit(
        loginUseCase: LoginUseCase(repo),
        validate2faUseCase: Validate2faUseCase(repo),
        resendOtpUseCase: ResendOtpUseCase(repo),
        verifySessionUseCase: VerifySessionUseCase(repo),
        logoutUseCase: LogoutUseCase(repo),
        registerUseCase: RegisterUseCase(repo),
        requestPinOtpUseCase: RequestPinOtpUseCase(repo),
        changePinUseCase: ChangePinUseCase(repo),
      );
    });

    tearDown(() => cubit.close());

    test('detecta conflicto 409 y permite cerrar sesion anterior con confirmacion',
        () async {
      const challenge = LoginChallenge(
        email: 'ana@correo.com',
        preAuthToken: 'pre-jwt',
        message: '2FA requerido',
        firstTime2fa: false,
        activeSessionElsewhere: true,
      );
      when(() => repo.login(email: 'ana@correo.com', password: 'Password1!'))
          .thenAnswer((_) async => challenge);

      await cubit.login(email: 'ana@correo.com', password: 'Password1!');
      expect(cubit.state.status, AuthStatus.requires2fa);
      expect(cubit.state.challenge?.activeSessionElsewhere, isTrue);

      when(() => repo.validate2fa(
            email: 'ana@correo.com',
            otp: '123456',
            preAuthToken: 'pre-jwt',
            forceClosePreviousSession: false,
          )).thenThrow(const SessionConflictException('Ya existe una sesión activa'));

      await cubit.validate2fa(otp: '123456');
      expect(cubit.state.status, AuthStatus.sessionConflict);

      when(() => repo.validate2fa(
            email: 'ana@correo.com',
            otp: '123456',
            preAuthToken: 'pre-jwt',
            forceClosePreviousSession: true,
          )).thenAnswer(
        (_) async => const AuthSession(email: 'ana@correo.com', token: 'real-jwt'),
      );

      await cubit.confirmClosePreviousSession();
      expect(cubit.state.status, AuthStatus.authenticated);
      expect(cubit.state.session?.token, 'real-jwt');
    });
  });

  group('CatalogCubit y HistoryCubit — filtros y paginacion', () {
    test('CatalogCubit filtra por categoria, busqueda y pagina resultados',
        () async {
      final repo = MockCatalogRepository();
      final products = List.generate(
        25,
        (i) => CatalogProduct(
          id: '$i',
          servicio: i < 15 ? 'TELCEL' : 'CFE',
          nombreProducto: i < 15 ? 'Telcel Recarga $i' : 'CFE Luz $i',
          idServicio: i < 15 ? '133' : '200',
          idProducto: '${100 + i}',
          idCatTipoServicio: i < 15 ? '1' : '10',
          tipoFront: i < 15 ? '1' : '2',
          hasDigitoVerificador: 'false',
          precioRaw: i < 15 ? '100.0' : '0',
          showAyuda: 'false',
          tipoReferencia: 'a',
          legend: 'Servicio digital',
          urlLogo: '/gestopago/logo/133',
        ),
      );
      when(() => repo.getCatalog(forceRefresh: false))
          .thenAnswer((_) async => products);

      final cubit = CatalogCubit(GetCatalogUseCase(repo));
      await cubit.loadCatalog();
      expect(cubit.state.visibleProducts.length, 20);
      expect(cubit.state.hasMore, isTrue);

      cubit.loadNextPage();
      expect(cubit.state.visibleProducts.length, 25);
      expect(cubit.state.hasMore, isFalse);

      cubit.selectCategory('CFE');
      expect(cubit.state.filteredProducts.length, 10);

      cubit.updateSearch('Luz 24');
      expect(cubit.state.filteredProducts.length, 1);

      await cubit.close();
    });

    test('HistoryCubit pagina operaciones exitosas y rechazos con filtros',
        () async {
      final repo = MockHistoryRepository();
      when(() => repo.getSuccessfulHistory(
            numeroCuenta: '0001',
            page: 0,
            limit: 20,
            soloExitosas: false,
          )).thenAnswer((_) async => List.generate(
            20,
            (i) => HistoryItem(
              folioTransaccion: i + 1,
              upc: 'UPC$i',
              producto: 'Prod $i',
              monto: 50,
              estatus: 'EXITOSA',
            ),
          ));
      when(() => repo.getSuccessfulHistory(
            numeroCuenta: '0001',
            page: 1,
            limit: 20,
            soloExitosas: false,
          )).thenAnswer((_) async => const [
            HistoryItem(
              folioTransaccion: 21,
              upc: 'UPC21',
              producto: 'Prod 21',
              monto: 100,
              estatus: 'RECHAZADA',
              motivoRechazo: 'PIN incorrecto',
            ),
          ]);

      final cubit = HistoryCubit(GetHistoryUseCase(repo));
      await cubit.loadInitial('0001');
      expect(cubit.state.items.length, 20);
      expect(cubit.state.hasMore, isTrue);

      await cubit.loadMore();
      expect(cubit.state.items.length, 21);
      expect(cubit.state.hasMore, isFalse);

      cubit.recordRejectedAttempt(
        upc: 'UPC999',
        producto: 'Telcel 100',
        monto: 100,
        motivoRechazo: 'NIP incorrecto',
      );
      expect(cubit.state.items.length, 22);

      cubit.setStatusFilter(HistoryStatusFilter.rejected);
      expect(cubit.state.filteredItems.length, 2);

      cubit.setStatusFilter(HistoryStatusFilter.successful);
      expect(cubit.state.filteredItems.length, 20);

      await cubit.close();
    });
  });
}
