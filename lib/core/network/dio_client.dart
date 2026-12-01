import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../constants/api_endpoints.dart';
import '../errors/app_exception.dart';
import '../security/secure_storage_service.dart';

typedef SessionExpiredCallback = void Function(String reason);

class DioClient {
  DioClient({
    required TokenStorage tokenStorage,
    String? baseUrl,
    SessionExpiredCallback? onSessionExpired,
    Dio? dio,
  })  : _tokenStorage = tokenStorage,
        _onSessionExpired = onSessionExpired,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
                connectTimeout: AppConfig.connectTimeout,
                receiveTimeout: AppConfig.receiveTimeout,
                sendTimeout: AppConfig.sendTimeout,
                headers: const {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
                validateStatus: (status) =>
                    status != null && status >= 200 && status < 300,
              ),
            ) {
    _dio.interceptors.addAll([
      _AuthHeaderInterceptor(_tokenStorage),
      _SanitizedLogInterceptor(),
      _ErrorMappingInterceptor(
        tokenStorage: _tokenStorage,
        onSessionExpired: (reason) => _onSessionExpired?.call(reason),
      ),
    ]);
  }

  final Dio _dio;
  final TokenStorage _tokenStorage;
  SessionExpiredCallback? _onSessionExpired;

  Dio get dio => _dio;

  String get baseUrl => _dio.options.baseUrl;

  void setSessionExpiredCallback(SessionExpiredCallback callback) {
    _onSessionExpired = callback;
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _extractAppException(e);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const UnexpectedServerException(
        'Ocurrió un inconveniente al consultar el servidor. Intenta nuevamente.',
      );
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _extractAppException(e);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const UnexpectedServerException(
        'Ocurrió un inconveniente al enviar tu solicitud. Intenta nuevamente.',
      );
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _extractAppException(e);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const UnexpectedServerException(
        'Ocurrió un inconveniente al actualizar tus datos. Intenta nuevamente.',
      );
    }
  }

  AppException _extractAppException(DioException e) {
    if (e.error is AppException) {
      return e.error as AppException;
    }
    return mapDioException(e);
  }

  static String _defaultMessageForStatus(int status) {
    switch (status) {
      case 400:
        return 'Algunos datos enviados no son válidos. Revisa la información e intenta nuevamente.';
      case 401:
        return 'Tu sesión ha expirado o las credenciales no son válidas.';
      case 403:
        return 'No tienes permiso para realizar esta acción.';
      case 404:
        return 'No encontramos la información o el servicio solicitado.';
      case 409:
        return 'Ya existe un registro o una operación en curso con estos mismos datos.';
      case 422:
        return 'La operación fue rechazada por el proveedor de pagos. No se realizó ningún cargo a tu cuenta.';
      case 502:
      case 503:
      case 504:
        return 'El servicio de pagos no está disponible temporalmente. No se realizó ningún cargo; intenta más tarde.';
      default:
        return 'Ocurrió un inconveniente temporal en el servidor. Intenta nuevamente en unos momentos.';
    }
  }

  static String humanizeApiMessage(
    Object? rawMessage, {
    int status = 500,
    String? providerCode,
  }) {
    try {
      final raw = rawMessage?.toString().trim() ?? '';
      final lower = raw.toLowerCase();

      if (providerCode == '55' ||
          lower.contains('validips') ||
          lower.contains('validationcompleted=false') ||
          lower.contains('isvalid=false') ||
          lower.contains('ip no autorizada')) {
        return 'La compra fue rechazada por el proveedor por restricción de origen (IP no autorizada). No se realizó ningún cargo a tu cuenta.';
      }

      if (lower.contains('sin_token') ||
          lower.contains('sin_conexion') ||
          lower.contains('error_cifrado') ||
          lower.contains('connection refused') ||
          lower.contains('socketexception')) {
        return 'No fue posible establecer comunicación con el proveedor de pagos en este momento. No se realizó ningún cargo; intenta más tarde.';
      }

      if (lower.contains('timeout') ||
          lower.contains('timed out') ||
          lower.contains('gateway timeout')) {
        return 'El proveedor tardó demasiado en responder. Revisa tu historial en unos momentos antes de volver a intentar.';
      }

      final looksTechnical = raw.isEmpty ||
          (raw.startsWith('{') && (raw.contains('=') || raw.contains('":'))) ||
          (raw.startsWith('<') && raw.endsWith('>')) ||
          raw.startsWith('[') ||
          RegExp(
            r'^(bad request|unauthorized|forbidden|not found|conflict|internal server error|bad gateway|service unavailable|unprocessable entity)$',
            caseSensitive: false,
          ).hasMatch(raw) ||
          RegExp(
            r'exception|feign|http_\d+|error_[a-z_]+|java\.|org\.springframework|hibernate|sqlstate|nullpointer|stacktrace|dioexception',
            caseSensitive: false,
          ).hasMatch(raw);

      if (looksTechnical) {
        return _defaultMessageForStatus(status);
      }
      return raw;
    } catch (_) {
      return _defaultMessageForStatus(status);
    }
  }

  static AppException mapDioException(DioException e) {
    try {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        return const RequestTimeoutException(
          'El servidor tardó demasiado en responder. Verifica tu conexión e intenta nuevamente.',
        );
      }
      if (e.type == DioExceptionType.connectionError || e.response == null) {
        return const NetworkException(
          'No fue posible conectar con el servidor. Verifica tu conexión a internet.',
        );
      }

      final status = e.response?.statusCode ?? 500;
      final rawData = e.response?.data;
      Object? rawMsg;
      Map<String, String>? fieldErrors;
      String? errorCode;
      String? providerCode;

      try {
        dynamic data = rawData;
        if (data is String && data.trim().isNotEmpty) {
          try {
            data = jsonDecode(data);
          } catch (_) {
            rawMsg = data;
          }
        }
        if (data is Map) {
          rawMsg = data['mensaje'] ?? data['message'] ?? data['error'];
          final rawErrors = data['errores'];
          if (rawErrors is Map) {
            errorCode = rawErrors['codigo']?.toString();
            providerCode = rawErrors['codigoProveedor']?.toString();
            fieldErrors = rawErrors.map(
              (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
            );
          }
        }
      } catch (_) {
        rawMsg = null;
      }

      final message = humanizeApiMessage(
        rawMsg,
        status: status,
        providerCode: providerCode,
      );

      final path = e.requestOptions.path;
      final isPublicAuthPath = path.endsWith(ApiEndpoints.login) ||
          path.endsWith(ApiEndpoints.validate2fa) ||
          path.endsWith(ApiEndpoints.resendOtp) ||
          path.endsWith(ApiEndpoints.register) ||
          path.endsWith(ApiEndpoints.checkEmail) ||
          path.endsWith(ApiEndpoints.checkCurp) ||
          path.endsWith(ApiEndpoints.checkRfc) ||
          path.endsWith(ApiEndpoints.requestPasswordReset) ||
          path.endsWith(ApiEndpoints.resetPassword);

      // Entering a wrong transactional PIN/password or OTP returns 401 from
      // payment or PIN endpoints, while the JWT session itself remains valid.
      final isCredentialAuthAction = path.endsWith(ApiEndpoints.payService) ||
          path.endsWith(ApiEndpoints.changePinSecure) ||
          path.endsWith(ApiEndpoints.viewPin) ||
          path.endsWith(ApiEndpoints.updatePin);
      final isWrongCredentialMsg = RegExp(
        r'pin|nip|password|contrase[nñ]a|otp|c[oó]digo',
        caseSensitive: false,
      ).hasMatch(message);

      switch (status) {
        case 400:
          return ValidationException(message, fieldErrors: fieldErrors);
        case 401:
          if (isPublicAuthPath ||
              (isCredentialAuthAction && isWrongCredentialMsg)) {
            return UnauthorizedException(message);
          }
          return SessionExpiredException(message);
        case 403:
          return ForbiddenException(message);
        case 404:
          return NotFoundException(message);
        case 409:
          if (errorCode == 'SESION_ACTIVA') {
            return SessionConflictException(message);
          }
          return DuplicateOperationException(message);
        case 422:
          return ProviderRejectedException(message, providerCode: providerCode);
        case 503:
          return ProviderUnavailableException(message);
        default:
          return UnexpectedServerException(message, statusCode: status);
      }
    } catch (_) {
      return const UnexpectedServerException(
        'Ocurrió un inconveniente temporal. Intenta nuevamente en unos momentos.',
      );
    }
  }
}

class _AuthHeaderInterceptor extends Interceptor {
  _AuthHeaderInterceptor(this._tokenStorage);

  final TokenStorage _tokenStorage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final deviceId = await _tokenStorage.getOrCreateDeviceId();
    options.headers['X-Device-Id'] = deviceId;

    final skipAuth = options.extra['skipAuth'] == true;
    if (!skipAuth && !options.headers.containsKey('Authorization')) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }
}

class _SanitizedLogInterceptor extends Interceptor {
  static const _sensitiveKeys = {
    'authorization',
    'x-pre-auth-token',
    'password',
    'nuevapassword',
    'passwordopin',
    'nuevopin',
    'pin',
    'nip',
    'otp',
    'totpsecret',
    'token',
    'preauthtoken',
  };

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint('[HTTP ->] ${options.method} ${options.path}');
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '[HTTP <-] ${response.statusCode} ${response.requestOptions.path}',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      final sanitized = _redact(err.response?.data);
      debugPrint(
        '[HTTP !!] ${err.response?.statusCode ?? err.type.name} '
        '${err.requestOptions.path} -> $sanitized',
      );
    }
    handler.next(err);
  }

  dynamic _redact(dynamic value) {
    if (value is Map) {
      return value.map((k, v) {
        if (_sensitiveKeys.contains(k.toString().toLowerCase())) {
          return MapEntry(k, '***');
        }
        return MapEntry(k, _redact(v));
      });
    }
    return value;
  }
}

class _ErrorMappingInterceptor extends Interceptor {
  _ErrorMappingInterceptor({
    required TokenStorage tokenStorage,
    required SessionExpiredCallback onSessionExpired,
  })  : _tokenStorage = tokenStorage,
        _onSessionExpired = onSessionExpired;

  final TokenStorage _tokenStorage;
  final SessionExpiredCallback _onSessionExpired;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final mapped = DioClient.mapDioException(err);
    if (mapped is SessionExpiredException) {
      await _tokenStorage.clearSession();
      _onSessionExpired(mapped.message);
    }
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: mapped,
        message: mapped.message,
      ),
    );
  }
}
