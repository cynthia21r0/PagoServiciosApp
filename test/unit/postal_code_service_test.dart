import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_mobile/core/services/postal_code_service.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);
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

void main() {
  group('PostalCodeService (Postalia)', () {
    test('parsea respuesta real de Postalia con colonias objeto y cachea por CP',
        () async {
      int calls = 0;
      String? authHeader;
      final dio = Dio();
      dio.httpClientAdapter = _StubAdapter((options) async {
        calls++;
        authHeader = options.headers['Authorization']?.toString();
        return ResponseBody.fromString(
          jsonEncode({
            'codigo_postal': '06600',
            'estado': 'Ciudad de México',
            'municipio': 'CUAUHTÉMOC',
            'ciudad': 'ciudad de méxico',
            'zona': 'Urbano',
            'colonias': [
              {'nombre': 'JUÁREZ', 'tipo': 'Colonia'},
              {'nombre': 'romA norte', 'tipo': 'Colonia'},
            ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = PostalCodeService(
        dio: dio,
        apiUrl: 'https://postalia.com.mx/api/codigos-postales',
        apiKey: 'test-key-123',
      );

      final first = await service.lookup('06600');
      final second = await service.lookup('06600');

      expect(calls, 1);
      expect(authHeader, 'Bearer test-key-123');
      expect(first.estadoEnum, 'CIUDAD_DE_MEXICO');
      expect(first.municipio, 'Cuauhtémoc');
      expect(first.ciudad, 'Ciudad de México');
      expect(first.colonias, ['Juárez', 'Roma Norte']);
      expect(second, first);
    });

    test('lanza PostalCodeException amigable ante 404', () async {
      final dio = Dio();
      dio.httpClientAdapter = _StubAdapter((_) async {
        return ResponseBody.fromString(
          jsonEncode({'message': 'Not found'}),
          404,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = PostalCodeService(dio: dio, apiKey: 'test-key');
      await expectLater(
        service.lookup('99999'),
        throwsA(isA<PostalCodeException>()),
      );
    });
  });
}
