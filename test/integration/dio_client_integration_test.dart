import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_mobile/core/errors/app_exception.dart';
import 'package:gestopago_mobile/core/network/dio_client.dart';
import 'package:gestopago_mobile/core/security/secure_storage_service.dart';
import 'package:gestopago_mobile/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:gestopago_mobile/features/history/data/history_repository_impl.dart';
import 'package:gestopago_mobile/features/purchases/data/purchase_repository_impl.dart';
import 'package:gestopago_mobile/features/purchases/domain/entities/purchase_entities.dart';

class InMemoryTokenStorage implements TokenStorage {
  String? _token;
  String? _email;
  String? _themeMode;
  final String _deviceId = 'mobile-test-device-1';

  @override
  Future<void> clearSession() async {
    _token = null;
    _email = null;
  }

  @override
  Future<String?> getAccessToken() async => _token;

  @override
  Future<String> getOrCreateDeviceId() async => _deviceId;

  @override
  Future<String?> getThemeMode() async => _themeMode;

  @override
  Future<String?> getUserEmail() async => _email;

  @override
  Future<void> saveAccessToken(String token) async => _token = token;

  @override
  Future<void> saveThemeMode(String mode) async => _themeMode = mode;

  @override
  Future<void> saveUserEmail(String email) async => _email = email;
}

class StubHttpAdapter implements HttpClientAdapter {
  StubHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody jsonResponse(Object payload, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(payload),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('Integracion HTTP con DioClient y repositorios', () {
    test('inyecta Authorization + X-Device-Id y cachea catalogo evitando llamadas repetidas',
        () async {
      final storage = InMemoryTokenStorage();
      await storage.saveAccessToken('jwt-activo-123');
      int calls = 0;
      String? capturedAuth;
      String? capturedDevice;

      final client = DioClient(tokenStorage: storage, baseUrl: 'http://localhost:8081');
      client.dio.httpClientAdapter = StubHttpAdapter((options) async {
        calls++;
        capturedAuth = options.headers['Authorization']?.toString();
        capturedDevice = options.headers['X-Device-Id']?.toString();
        return jsonResponse([
          {
            'id': '1',
            'servicio': 'TELCEL',
            'nombreProducto': 'TELCEL 100',
            'idServicio': '133',
            'idProducto': '582',
            'idCatTipoServicio': '1',
            'tipoFront': '1',
            'precio': '100.0',
            'legend': 'Recarga',
            'urlLogo': '/gestopago/logo/133',
          }
        ], 200);
      });

      final repo = CatalogRepositoryImpl(client);
      final first = await repo.getCatalog();
      final second = await repo.getCatalog();

      expect(first.length, 1);
      expect(second.length, 1);
      expect(calls, 1);
      expect(capturedAuth, 'Bearer jwt-activo-123');
      expect(capturedDevice, 'mobile-test-device-1');
    });

    test('401 en endpoint protegido dispara callback de sesion expirada y limpia tokens',
        () async {
      final storage = InMemoryTokenStorage();
      await storage.saveAccessToken('jwt-expulsado');
      String? expiredReason;

      final client = DioClient(
        tokenStorage: storage,
        baseUrl: 'http://localhost:8081',
        onSessionExpired: (reason) => expiredReason = reason,
      );
      client.dio.httpClientAdapter = StubHttpAdapter((_) async {
        return jsonResponse({
          'mensaje':
              'Tu sesión ha sido cerrada porque se inició sesión en otro dispositivo',
          'status': 401,
        }, 401);
      });

      final repo = HistoryRepositoryImpl(client);
      await expectLater(
        repo.getSuccessfulHistory(numeroCuenta: '0000000001'),
        throwsA(isA<SessionExpiredException>()),
      );
      expect(expiredReason, contains('otro dispositivo'));
      expect(await storage.getAccessToken(), isNull);
    });

    test('401 por PIN incorrecto en /transacciones/pagar NO cierra la sesion',
        () async {
      final storage = InMemoryTokenStorage();
      await storage.saveAccessToken('jwt-activo-pin');
      String? expiredReason;

      final client = DioClient(
        tokenStorage: storage,
        baseUrl: 'http://localhost:8081',
        onSessionExpired: (reason) => expiredReason = reason,
      );
      client.dio.httpClientAdapter = StubHttpAdapter((_) async {
        return jsonResponse({
          'mensaje': 'El password o PIN de autorizacion es incorrecto',
          'status': 401,
        }, 401);
      });

      final repo = PurchaseRepositoryImpl(client);
      const req = PurchaseRequest(
        numeroCuenta: '0000000001',
        idProducto: '582',
        idServicio: '133',
        telefonoOreferencia: '5512345678',
        passwordOPin: '0000',
        claveIdempotencia: '6f1c2b3a-1111-4222-8333-444455556666',
      );

      await expectLater(
        repo.executePurchase(req),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(expiredReason, isNull);
      expect(await storage.getAccessToken(), 'jwt-activo-pin');
    });

    test('compra exitosa parsea TransaccionResponseDTO y 422 lanza ProviderRejectedException',
        () async {
      final storage = InMemoryTokenStorage();
      await storage.saveAccessToken('jwt-valido');
      int call = 0;

      final client = DioClient(tokenStorage: storage, baseUrl: 'http://localhost:8081');
      client.dio.httpClientAdapter = StubHttpAdapter((_) async {
        call++;
        if (call == 1) {
          return jsonResponse({
            'codigo': 200,
            'status': 200,
            'mensaje': 'Pago exitoso',
            'data': {
              'folioTransaccion': 99,
              'numeroCuenta': '0000000001',
              'claveIdempotencia': '6f1c2b3a-1111-4222-8333-444455556666',
              'upc': '987654321012',
              'numAutorizacion': 'AUTH-01',
              'producto': 'TELCEL 100',
              'monto': 100.0,
              'nuevoSaldo': 400.0,
              'estatus': 'EXITOSA',
              'mensaje': 'Pago exitoso',
            },
          }, 200);
        }
        return jsonResponse({
          'mensaje': 'Rechazado por proveedor',
          'status': 422,
          'errores': {'codigoProveedor': '82'},
        }, 422);
      });

      final repo = PurchaseRepositoryImpl(client);
      const req = PurchaseRequest(
        numeroCuenta: '0000000001',
        idProducto: '582',
        idServicio: '133',
        telefonoOreferencia: '5512345678',
        passwordOPin: '1234',
        claveIdempotencia: '6f1c2b3a-1111-4222-8333-444455556666',
      );

      final ok = await repo.executePurchase(req);
      expect(ok.isSuccessful, isTrue);
      expect(ok.folioTransaccion, 99);

      await expectLater(
        repo.executePurchase(req),
        throwsA(isA<ProviderRejectedException>()),
      );
    });
  });
}
