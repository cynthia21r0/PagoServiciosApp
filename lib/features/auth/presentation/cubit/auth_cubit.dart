import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/auth_entities.dart';
import '../../domain/usecases/auth_usecases.dart';

enum AuthStatus {
  initial,
  checking,
  unauthenticated,
  submitting,
  requires2fa,
  sessionConflict,
  authenticated,
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initial,
    this.session,
    this.challenge,
    this.pendingOtp,
    this.errorMessage,
    this.infoMessage,
    this.registrationResult,
    this.isBusy = false,
  });

  final AuthStatus status;
  final AuthSession? session;
  final LoginChallenge? challenge;
  final String? pendingOtp;
  final String? errorMessage;
  final String? infoMessage;
  final RegistrationResult? registrationResult;
  final bool isBusy;

  bool get isAuthenticated => status == AuthStatus.authenticated && session != null;

  AuthState copyWith({
    AuthStatus? status,
    AuthSession? session,
    LoginChallenge? challenge,
    String? pendingOtp,
    String? errorMessage,
    String? infoMessage,
    RegistrationResult? registrationResult,
    bool? isBusy,
    bool clearError = false,
    bool clearInfo = false,
    bool clearSession = false,
    bool clearChallenge = false,
    bool clearRegistration = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: clearSession ? null : (session ?? this.session),
      challenge: clearChallenge ? null : (challenge ?? this.challenge),
      pendingOtp: clearChallenge ? null : (pendingOtp ?? this.pendingOtp),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      registrationResult: clearRegistration ? null : (registrationResult ?? this.registrationResult),
      isBusy: isBusy ?? this.isBusy,
    );
  }

  @override
  List<Object?> get props => [
        status,
        session,
        challenge,
        pendingOtp,
        errorMessage,
        infoMessage,
        registrationResult,
        isBusy,
      ];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required LoginUseCase loginUseCase,
    required Validate2faUseCase validate2faUseCase,
    required ResendOtpUseCase resendOtpUseCase,
    required VerifySessionUseCase verifySessionUseCase,
    required LogoutUseCase logoutUseCase,
    required RegisterUseCase registerUseCase,
    required RequestPinOtpUseCase requestPinOtpUseCase,
    required ChangePinUseCase changePinUseCase,
    RevealPinUseCase? revealPinUseCase,
    RequestPasswordResetUseCase? requestPasswordResetUseCase,
    ResetPasswordUseCase? resetPasswordUseCase,
    GetProfileUseCase? getProfileUseCase,
    UpdateProfileUseCase? updateProfileUseCase,
    CheckEmailAvailableUseCase? checkEmailAvailableUseCase,
    CheckCurpAvailableUseCase? checkCurpAvailableUseCase,
    CheckRfcAvailableUseCase? checkRfcAvailableUseCase,
    Duration sessionPollInterval = const Duration(seconds: 4),
  })  : _loginUseCase = loginUseCase,
        _validate2faUseCase = validate2faUseCase,
        _resendOtpUseCase = resendOtpUseCase,
        _verifySessionUseCase = verifySessionUseCase,
        _logoutUseCase = logoutUseCase,
        _registerUseCase = registerUseCase,
        _requestPinOtpUseCase = requestPinOtpUseCase,
        _changePinUseCase = changePinUseCase,
        _revealPinUseCase = revealPinUseCase,
        _requestPasswordResetUseCase = requestPasswordResetUseCase,
        _resetPasswordUseCase = resetPasswordUseCase,
        _getProfileUseCase = getProfileUseCase,
        _updateProfileUseCase = updateProfileUseCase,
        _checkEmailAvailableUseCase = checkEmailAvailableUseCase,
        _checkCurpAvailableUseCase = checkCurpAvailableUseCase,
        _checkRfcAvailableUseCase = checkRfcAvailableUseCase,
        _sessionPollInterval = sessionPollInterval,
        super(const AuthState());

  final LoginUseCase _loginUseCase;
  final Validate2faUseCase _validate2faUseCase;
  final ResendOtpUseCase _resendOtpUseCase;
  final VerifySessionUseCase _verifySessionUseCase;
  final LogoutUseCase _logoutUseCase;
  final RegisterUseCase _registerUseCase;
  final RequestPinOtpUseCase _requestPinOtpUseCase;
  final ChangePinUseCase _changePinUseCase;
  final RevealPinUseCase? _revealPinUseCase;
  final RequestPasswordResetUseCase? _requestPasswordResetUseCase;
  final ResetPasswordUseCase? _resetPasswordUseCase;
  final GetProfileUseCase? _getProfileUseCase;
  final UpdateProfileUseCase? _updateProfileUseCase;
  final CheckEmailAvailableUseCase? _checkEmailAvailableUseCase;
  final CheckCurpAvailableUseCase? _checkCurpAvailableUseCase;
  final CheckRfcAvailableUseCase? _checkRfcAvailableUseCase;
  final Duration _sessionPollInterval;

  Timer? _sessionMonitorTimer;
  bool _isForeground = true;
  bool _isPollingSession = false;

  void setAppForeground(bool isForeground) {
    _isForeground = isForeground;
    if (!isForeground) {
      _stopSessionMonitor();
      return;
    }
    if (state.status == AuthStatus.authenticated) {
      _startSessionMonitor();
      unawaited(_pollSessionStatus());
    }
  }

  void _startSessionMonitor() {
    _sessionMonitorTimer?.cancel();
    if (!_isForeground ||
        isClosed ||
        _sessionPollInterval <= Duration.zero ||
        state.status != AuthStatus.authenticated) {
      return;
    }
    _sessionMonitorTimer = Timer.periodic(_sessionPollInterval, (_) {
      unawaited(_pollSessionStatus());
    });
  }

  void _stopSessionMonitor() {
    _sessionMonitorTimer?.cancel();
    _sessionMonitorTimer = null;
  }

  Future<void> _pollSessionStatus() async {
    if (_isPollingSession ||
        !_isForeground ||
        isClosed ||
        state.status != AuthStatus.authenticated) {
      return;
    }
    _isPollingSession = true;
    try {
      final session = await _verifySessionUseCase();
      if (isClosed || state.status != AuthStatus.authenticated) return;
      if (session == null) {
        handleSessionExpired(
          'Tu sesión ha sido cerrada porque se inició sesión en otro dispositivo.',
        );
      } else if (session != state.session) {
        emit(state.copyWith(
          status: AuthStatus.authenticated,
          session: session,
        ));
      }
    } on SessionExpiredException catch (e) {
      if (!isClosed) {
        handleSessionExpired(e.message);
      }
    } catch (_) {
      // Ignore transient network errors during background heartbeat checks.
    } finally {
      _isPollingSession = false;
    }
  }

  @override
  Future<void> close() {
    _stopSessionMonitor();
    return super.close();
  }

  Future<void> checkSession() async {
    emit(state.copyWith(status: AuthStatus.checking, clearError: true, clearInfo: true));
    try {
      final session = await _verifySessionUseCase();
      if (session != null) {
        emit(state.copyWith(
          status: AuthStatus.authenticated,
          session: session,
          clearChallenge: true,
          isBusy: false,
        ));
        _startSessionMonitor();
      } else {
        _stopSessionMonitor();
        emit(state.copyWith(
          status: AuthStatus.unauthenticated,
          clearSession: true,
          clearChallenge: true,
          isBusy: false,
        ));
      }
    } on AppException catch (e) {
      _stopSessionMonitor();
      emit(state.copyWith(
        status: AuthStatus.unauthenticated,
        clearSession: true,
        clearChallenge: true,
        errorMessage: e.message,
        isBusy: false,
      ));
    } catch (_) {
      _stopSessionMonitor();
      emit(state.copyWith(
        status: AuthStatus.unauthenticated,
        clearSession: true,
        clearChallenge: true,
        isBusy: false,
      ));
    }
  }

  Future<void> login({required String email, required String password}) async {
    if (state.isBusy) return;
    final cleanEmail = email.trim();
    final cleanPassword = password.trim();
    emit(state.copyWith(
      status: AuthStatus.submitting,
      isBusy: true,
      clearError: true,
      clearInfo: true,
      clearRegistration: true,
    ));
    try {
      final challenge = await _loginUseCase(
        email: cleanEmail,
        password: cleanPassword,
      );
      emit(state.copyWith(
        status: AuthStatus.requires2fa,
        challenge: challenge,
        infoMessage: challenge.message,
        isBusy: false,
      ));
    } on AppException catch (e) {
      emit(state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: e.message,
        isBusy: false,
      ));
    } catch (_) {
      emit(state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: 'No se pudo iniciar sesión. Intenta nuevamente.',
        isBusy: false,
      ));
    }
  }

  Future<void> validate2fa({
    required String otp,
    bool forceClosePreviousSession = false,
  }) async {
    final challenge = state.challenge;
    if (challenge == null || state.isBusy) return;
    final cleanOtp = otp.trim();

    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    try {
      final session = await _validate2faUseCase(
        email: challenge.email.trim(),
        otp: cleanOtp,
        preAuthToken: challenge.preAuthToken,
        forceClosePreviousSession: forceClosePreviousSession,
      );
      emit(state.copyWith(
        status: AuthStatus.authenticated,
        session: session,
        clearChallenge: true,
        isBusy: false,
      ));
      _startSessionMonitor();
    } on SessionConflictException catch (e) {
      emit(state.copyWith(
        status: AuthStatus.sessionConflict,
        pendingOtp: cleanOtp,
        errorMessage: e.message,
        isBusy: false,
      ));
    } on AppException catch (e) {
      emit(state.copyWith(
        status: AuthStatus.requires2fa,
        errorMessage: e.message,
        isBusy: false,
      ));
    } catch (_) {
      emit(state.copyWith(
        status: AuthStatus.requires2fa,
        errorMessage: 'Error al validar el código de seguridad.',
        isBusy: false,
      ));
    }
  }

  Future<void> confirmClosePreviousSession() async {
    final otp = state.pendingOtp;
    if (otp == null || otp.isEmpty) return;
    await validate2fa(otp: otp, forceClosePreviousSession: true);
  }

  void cancelSessionConflict() {
    emit(state.copyWith(
      status: AuthStatus.requires2fa,
      clearError: true,
      isBusy: false,
    ));
  }

  Future<void> resendEmailOtp() async {
    final challenge = state.challenge;
    if (challenge == null || state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    try {
      final msg = await _resendOtpUseCase(
        email: challenge.email,
        preAuthToken: challenge.preAuthToken,
      );
      emit(state.copyWith(infoMessage: msg, isBusy: false));
    } on AppException catch (e) {
      emit(state.copyWith(errorMessage: e.message, isBusy: false));
    } catch (_) {
      emit(state.copyWith(
        errorMessage: 'No se pudo enviar el código al correo.',
        isBusy: false,
      ));
    }
  }

  Future<void> register(RegisterParams params) async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true, clearRegistration: true));
    try {
      final result = await _registerUseCase(params);
      emit(state.copyWith(
        status: AuthStatus.unauthenticated,
        registrationResult: result,
        infoMessage: '${result.message}. Tu cuenta es ${result.accountNumber}. Inicia sesión para continuar.',
        isBusy: false,
      ));
    } on AppException catch (e) {
      final details = e.fieldErrors != null && e.fieldErrors!.isNotEmpty
          ? ' (${e.fieldErrors!.values.join(', ')})'
          : '';
      emit(state.copyWith(
        errorMessage: '${e.message}$details',
        isBusy: false,
      ));
    } catch (_) {
      emit(state.copyWith(
        errorMessage: 'No se pudo completar el registro.',
        isBusy: false,
      ));
    }
  }

  Future<String> requestPinOtp() async {
    return _requestPinOtpUseCase();
  }

  Future<String> changePin({
    required String password,
    required String otp,
    required String newPin,
  }) async {
    return _changePinUseCase(
      password: password.trim(),
      otp: otp.trim(),
      newPin: newPin.trim(),
    );
  }

  Future<bool?> checkEmailAvailable(String email) async {
    final useCase = _checkEmailAvailableUseCase;
    if (useCase == null) return null;
    try {
      return await useCase(email.trim());
    } catch (_) {
      return null;
    }
  }

  Future<bool?> checkCurpAvailable(String curp) async {
    final useCase = _checkCurpAvailableUseCase;
    if (useCase == null) return null;
    try {
      return await useCase(curp.trim().toUpperCase());
    } catch (_) {
      return null;
    }
  }

  Future<String> revealPin(String password) async {
    final useCase = _revealPinUseCase;
    if (useCase == null) {
      throw const UnexpectedServerException('Consulta de NIP no disponible en este momento.');
    }
    return useCase(password: password);
  }

  Future<({String message, String? maskedEmail})> requestPasswordReset(
    String email,
  ) async {
    final useCase = _requestPasswordResetUseCase;
    if (useCase == null) {
      throw const UnexpectedServerException(
        'Recuperación de contraseña no disponible en este momento.',
      );
    }
    return useCase(email: email);
  }

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    final useCase = _resetPasswordUseCase;
    if (useCase == null) {
      throw const UnexpectedServerException(
        'Restablecimiento de contraseña no disponible en este momento.',
      );
    }
    return useCase(email: email, otp: otp, newPassword: newPassword);
  }

  Future<UserProfile> getProfile() async {
    final useCase = _getProfileUseCase;
    if (useCase == null) {
      throw const UnexpectedServerException('Perfil no disponible en este momento.');
    }
    return useCase();
  }

  Future<UserProfile> updateProfile(UpdateProfileParams params) async {
    final useCase = _updateProfileUseCase;
    if (useCase == null) {
      throw const UnexpectedServerException(
        'Actualización de perfil no disponible en este momento.',
      );
    }
    return useCase(params);
  }

  Future<bool?> checkRfcAvailable(String rfc) async {
    final useCase = _checkRfcAvailableUseCase;
    if (useCase == null) return null;
    try {
      return await useCase(rfc.trim().toUpperCase());
    } catch (_) {
      return null;
    }
  }

  /// Explicitly verifies the current session against the backend without clearing
  /// navigation state unless the server actually rejects the token.
  Future<AuthSession?> verifySessionWithServer() async {
    final session = await _verifySessionUseCase();
    if (session != null) {
      emit(state.copyWith(
        status: AuthStatus.authenticated,
        session: session,
      ));
      _startSessionMonitor();
    }
    return session;
  }

  Future<void> logout() async {
    _stopSessionMonitor();
    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    try {
      await _logoutUseCase();
    } catch (_) {
      // Even if network fails during logout, local session is already wiped.
    }
    emit(const AuthState(
      status: AuthStatus.unauthenticated,
      infoMessage: 'Sesión cerrada de forma segura.',
    ));
  }

  void handleSessionExpired(String reason) {
    _stopSessionMonitor();
    if (state.status == AuthStatus.unauthenticated && state.errorMessage == reason) {
      return;
    }
    emit(AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: reason,
    ));
  }

  void backToLogin() {
    _stopSessionMonitor();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  void clearMessages() {
    emit(state.copyWith(clearError: true, clearInfo: true));
  }
}
