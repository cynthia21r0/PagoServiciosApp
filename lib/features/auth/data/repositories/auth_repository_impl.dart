import '../../../../core/errors/app_exception.dart';
import '../../../../core/security/secure_storage_service.dart';
import '../../domain/entities/auth_entities.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required TokenStorage tokenStorage,
  })  : _remote = remoteDataSource,
        _storage = tokenStorage;

  final AuthRemoteDataSource _remote;
  final TokenStorage _storage;

  @override
  Future<LoginChallenge> login({
    required String email,
    required String password,
  }) =>
      _remote.login(email: email, password: password);

  @override
  Future<AuthSession> validate2fa({
    required String email,
    required String otp,
    required String preAuthToken,
    bool forceClosePreviousSession = false,
  }) async {
    final token = await _remote.validate2fa(
      email: email,
      otp: otp,
      preAuthToken: preAuthToken,
      forceClosePreviousSession: forceClosePreviousSession,
    );
    await _storage.saveAccessToken(token);
    await _storage.saveUserEmail(email);
    return AuthSession(email: email, token: token);
  }

  @override
  Future<String> resendEmailOtp({
    required String email,
    required String preAuthToken,
  }) =>
      _remote.resendEmailOtp(email: email, preAuthToken: preAuthToken);

  @override
  Future<AuthSession?> verifyCurrentSession() async {
    final token = await _storage.getAccessToken();
    if (token == null || token.isEmpty) {
      return null;
    }
    final data = await _remote.verifySession();
    if (data['valida'] == false ||
        data['activa'] == false ||
        data['authenticated'] == false) {
      await _storage.clearSession();
      throw SessionExpiredException(
        data['mensaje']?.toString() ??
            'Tu sesión ha sido cerrada porque se inició sesión en otro dispositivo.',
      );
    }
    final email = data['correo']?.toString() ?? (await _storage.getUserEmail()) ?? '';
    final hasPin = data['tienePin'] == true;
    await _storage.saveUserEmail(email);
    return AuthSession(email: email, token: token, hasPin: hasPin);
  }

  @override
  Future<void> logout() async {
    try {
      await _remote.logout();
    } finally {
      await _storage.clearSession();
    }
  }

  @override
  Future<bool> isEmailAvailable(String email) => _remote.isEmailAvailable(email);

  @override
  Future<bool> isCurpAvailable(String curp) => _remote.isCurpAvailable(curp);

  @override
  Future<bool> isRfcAvailable(String rfc) => _remote.isRfcAvailable(rfc);

  @override
  Future<RegistrationResult> register(RegisterParams params) => _remote.register(params);

  @override
  Future<String> requestPinOtp() => _remote.requestPinOtp();

  @override
  Future<String> changePinSecure({
    required String password,
    required String otp,
    required String newPin,
  }) =>
      _remote.changePinSecure(password: password, otp: otp, newPin: newPin);

  @override
  Future<String> revealPin({required String password}) =>
      _remote.revealPin(password: password);

  @override
  Future<({String message, String? maskedEmail})> requestPasswordReset({
    required String email,
  }) =>
      _remote.requestPasswordReset(email: email);

  @override
  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) =>
      _remote.resetPassword(email: email, otp: otp, newPassword: newPassword);

  @override
  Future<UserProfile> getProfile() => _remote.getProfile();

  @override
  Future<UserProfile> updateProfile(UpdateProfileParams params) =>
      _remote.updateProfile(params);
}
