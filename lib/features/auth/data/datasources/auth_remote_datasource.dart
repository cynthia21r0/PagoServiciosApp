import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/auth_entities.dart';

class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._client);

  final DioClient _client;

  Future<LoginChallenge> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    final cleanPassword = password.trim();
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.login,
      data: {'correo': cleanEmail, 'password': cleanPassword},
      options: Options(extra: const {'skipAuth': true}),
    );

    final body = response.data;
    if (body == null || body['preAuthToken'] == null) {
      throw const UnexpectedServerException('Respuesta inválida del servidor al iniciar sesión.');
    }

    return LoginChallenge(
      email: cleanEmail,
      preAuthToken: body['preAuthToken'].toString(),
      message: body['mensaje']?.toString() ?? 'Verificación 2FA requerida.',
      firstTime2fa: body['primerRegistro2FA'] == true,
      activeSessionElsewhere: body['sesionActivaEnOtroDispositivo'] == true,
      otpAuthUrl: body['otpAuthUrl']?.toString(),
      totpSecret: body['totpSecret']?.toString(),
      maskedPhone: body['telefonoEnmascarado']?.toString(),
      maskedEmail: body['correoEnmascarado']?.toString(),
    );
  }

  Future<String> validate2fa({
    required String email,
    required String otp,
    required String preAuthToken,
    required bool forceClosePreviousSession,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.validate2fa,
      data: {
        'correo': email.trim(),
        'otp': otp.trim(),
        'forzarCierreSesion': forceClosePreviousSession,
      },
      options: Options(
        headers: {'X-Pre-Auth-Token': preAuthToken},
        extra: const {'skipAuth': true},
      ),
    );

    final body = response.data;
    final token = body?['token']?.toString();
    if (token == null || token.isEmpty) {
      throw const UnexpectedServerException('El servidor no devolvió un token de acceso válido.');
    }
    return token;
  }

  Future<String> resendEmailOtp({
    required String email,
    required String preAuthToken,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.resendOtp,
      data: {'correo': email.trim()},
      options: Options(
        headers: {'X-Pre-Auth-Token': preAuthToken},
        extra: const {'skipAuth': true},
      ),
    );
    return response.data?['mensaje']?.toString() ?? 'Código enviado a tu correo.';
  }

  Future<Map<String, dynamic>> verifySession() async {
    final response = await _client.get<Map<String, dynamic>>(ApiEndpoints.verifySession);
    if (response.data == null) {
      throw const SessionExpiredException('Sesión inválida.');
    }
    return response.data!;
  }

  Future<void> logout() async {
    await _client.post<Map<String, dynamic>>(ApiEndpoints.logout);
  }

  Future<bool> isEmailAvailable(String email) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiEndpoints.checkEmail,
      queryParameters: {'correo': email.trim()},
      options: Options(extra: const {'skipAuth': true}),
    );
    return response.data?['disponible'] == true;
  }

  Future<bool> isCurpAvailable(String curp) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiEndpoints.checkCurp,
      queryParameters: {'curp': curp.trim().toUpperCase()},
      options: Options(extra: const {'skipAuth': true}),
    );
    return response.data?['disponible'] == true;
  }

  Future<bool> isRfcAvailable(String rfc) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiEndpoints.checkRfc,
      queryParameters: {'rfc': rfc.trim().toUpperCase()},
      options: Options(extra: const {'skipAuth': true}),
    );
    return response.data?['disponible'] == true;
  }

  Future<RegistrationResult> register(RegisterParams params) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.register,
      data: params.toJson(),
      options: Options(extra: const {'skipAuth': true}),
    );
    final body = response.data ?? const {};
    final telClean = params.telefono.trim();
    final fallbackPin =
        telClean.length >= 4 ? telClean.substring(telClean.length - 4) : '1234';
    final serverPin = body['nipInicial']?.toString().trim();
    return RegistrationResult(
      message: body['mensaje']?.toString() ?? 'Registro exitoso',
      accountNumber: body['numeroCuenta']?.toString() ?? '',
      initialBalance: (body['saldoInicial'] as num?)?.toDouble() ?? 0.0,
      email: body['correo']?.toString() ?? params.correo,
      initialPin:
          (serverPin != null && serverPin.isNotEmpty) ? serverPin : fallbackPin,
    );
  }

  Future<String> requestPinOtp() async {
    final response = await _client.post<Map<String, dynamic>>(ApiEndpoints.requestPinOtp);
    return response.data?['mensaje']?.toString() ?? 'Código 2FA enviado a tu correo.';
  }

  Future<String> changePinSecure({
    required String password,
    required String otp,
    required String newPin,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.changePinSecure,
      data: {
        'password': password.trim(),
        'otp': otp.trim(),
        'nuevoPin': newPin.trim(),
      },
    );
    return response.data?['mensaje']?.toString() ?? 'NIP actualizado exitosamente.';
  }

  Future<String> revealPin({required String password}) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.viewPin,
      data: {'password': password.trim()},
    );
    final nip = response.data?['nip']?.toString().trim() ?? '';
    if (nip.isEmpty) {
      throw const UnexpectedServerException('El servidor no devolvió un NIP válido.');
    }
    return nip;
  }

  Future<({String message, String? maskedEmail})> requestPasswordReset({
    required String email,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.requestPasswordReset,
      data: {'correo': email.trim().toLowerCase()},
      options: Options(extra: const {'skipAuth': true}),
    );
    final body = response.data ?? const {};
    return (
      message: body['mensaje']?.toString() ??
          'Código de recuperación enviado a tu correo.',
      maskedEmail: body['correoEnmascarado']?.toString(),
    );
  }

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.resetPassword,
      data: {
        'correo': email.trim().toLowerCase(),
        'otp': otp.trim(),
        'nuevaPassword': newPassword,
      },
      options: Options(extra: const {'skipAuth': true}),
    );
    return response.data?['mensaje']?.toString() ??
        'Contraseña restablecida exitosamente. Ya puedes iniciar sesión.';
  }

  Future<UserProfile> getProfile() async {
    final response = await _client.get<Map<String, dynamic>>(ApiEndpoints.profile);
    return UserProfile.fromJson(response.data ?? const {});
  }

  Future<UserProfile> updateProfile(UpdateProfileParams params) async {
    final response = await _client.put<Map<String, dynamic>>(
      ApiEndpoints.profile,
      data: params.toJson(),
    );
    return UserProfile.fromJson(response.data ?? const {});
  }
}
