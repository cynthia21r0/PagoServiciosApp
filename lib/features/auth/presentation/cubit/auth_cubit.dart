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
    CheckEmailAvailableUseCase? checkEmailAvailableUseCase,
  })  : _loginUseCase = loginUseCase,
        _validate2faUseCase = validate2faUseCase,
        _resendOtpUseCase = resendOtpUseCase,
        _verifySessionUseCase = verifySessionUseCase,
        _logoutUseCase = logoutUseCase,
        _registerUseCase = registerUseCase,
        _requestPinOtpUseCase = requestPinOtpUseCase,
        _changePinUseCase = changePinUseCase,
        _checkEmailAvailableUseCase = checkEmailAvailableUseCase,
        super(const AuthState());

  final LoginUseCase _loginUseCase;
  final Validate2faUseCase _validate2faUseCase;
  final ResendOtpUseCase _resendOtpUseCase;
  final VerifySessionUseCase _verifySessionUseCase;
  final LogoutUseCase _logoutUseCase;
  final RegisterUseCase _registerUseCase;
  final RequestPinOtpUseCase _requestPinOtpUseCase;
  final ChangePinUseCase _changePinUseCase;
  final CheckEmailAvailableUseCase? _checkEmailAvailableUseCase;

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
      } else {
        emit(state.copyWith(
          status: AuthStatus.unauthenticated,
          clearSession: true,
          clearChallenge: true,
          isBusy: false,
        ));
      }
    } on AppException catch (e) {
      emit(state.copyWith(
        status: AuthStatus.unauthenticated,
        clearSession: true,
        clearChallenge: true,
        errorMessage: e.message,
        isBusy: false,
      ));
    } catch (_) {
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
    emit(state.copyWith(
      status: AuthStatus.submitting,
      isBusy: true,
      clearError: true,
      clearInfo: true,
      clearRegistration: true,
    ));
    try {
      final challenge = await _loginUseCase(email: email, password: password);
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

    emit(state.copyWith(isBusy: true, clearError: true, clearInfo: true));
    try {
      final session = await _validate2faUseCase(
        email: challenge.email,
        otp: otp,
        preAuthToken: challenge.preAuthToken,
        forceClosePreviousSession: forceClosePreviousSession,
      );
      emit(state.copyWith(
        status: AuthStatus.authenticated,
        session: session,
        clearChallenge: true,
        isBusy: false,
      ));
    } on SessionConflictException catch (e) {
      emit(state.copyWith(
        status: AuthStatus.sessionConflict,
        pendingOtp: otp.trim(),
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
    return _changePinUseCase(password: password, otp: otp, newPin: newPin);
  }

  Future<bool?> checkEmailAvailable(String email) async {
    final useCase = _checkEmailAvailableUseCase;
    if (useCase == null) return null;
    try {
      return await useCase(email);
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
    }
    return session;
  }

  Future<void> logout() async {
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
    if (state.status == AuthStatus.unauthenticated && state.errorMessage == reason) {
      return;
    }
    emit(AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: reason,
    ));
  }

  void backToLogin() {
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  void clearMessages() {
    emit(state.copyWith(clearError: true, clearInfo: true));
  }
}
