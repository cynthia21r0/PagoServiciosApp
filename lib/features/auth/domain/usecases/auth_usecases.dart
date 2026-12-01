import '../entities/auth_entities.dart';
import '../repositories/auth_repository.dart';

class LoginUseCase {
  const LoginUseCase(this._repository);
  final AuthRepository _repository;

  Future<LoginChallenge> call({required String email, required String password}) =>
      _repository.login(email: email.trim().toLowerCase(), password: password);
}

class Validate2faUseCase {
  const Validate2faUseCase(this._repository);
  final AuthRepository _repository;

  Future<AuthSession> call({
    required String email,
    required String otp,
    required String preAuthToken,
    bool forceClosePreviousSession = false,
  }) =>
      _repository.validate2fa(
        email: email.trim().toLowerCase(),
        otp: otp.trim(),
        preAuthToken: preAuthToken,
        forceClosePreviousSession: forceClosePreviousSession,
      );
}

class ResendOtpUseCase {
  const ResendOtpUseCase(this._repository);
  final AuthRepository _repository;

  Future<String> call({required String email, required String preAuthToken}) =>
      _repository.resendEmailOtp(
        email: email.trim().toLowerCase(),
        preAuthToken: preAuthToken,
      );
}

class VerifySessionUseCase {
  const VerifySessionUseCase(this._repository);
  final AuthRepository _repository;

  Future<AuthSession?> call() => _repository.verifyCurrentSession();
}

class LogoutUseCase {
  const LogoutUseCase(this._repository);
  final AuthRepository _repository;

  Future<void> call() => _repository.logout();
}

class RegisterUseCase {
  const RegisterUseCase(this._repository);
  final AuthRepository _repository;

  Future<RegistrationResult> call(RegisterParams params) => _repository.register(params);
}

class RequestPinOtpUseCase {
  const RequestPinOtpUseCase(this._repository);
  final AuthRepository _repository;

  Future<String> call() => _repository.requestPinOtp();
}

class ChangePinUseCase {
  const ChangePinUseCase(this._repository);
  final AuthRepository _repository;

  Future<String> call({
    required String password,
    required String otp,
    required String newPin,
  }) =>
      _repository.changePinSecure(
        password: password,
        otp: otp.trim(),
        newPin: newPin.trim(),
      );
}

class CheckEmailAvailableUseCase {
  const CheckEmailAvailableUseCase(this._repository);
  final AuthRepository _repository;

  Future<bool> call(String email) =>
      _repository.isEmailAvailable(email.trim().toLowerCase());
}

class CheckCurpAvailableUseCase {
  const CheckCurpAvailableUseCase(this._repository);
  final AuthRepository _repository;

  Future<bool> call(String curp) =>
      _repository.isCurpAvailable(curp.trim().toUpperCase());
}

class CheckRfcAvailableUseCase {
  const CheckRfcAvailableUseCase(this._repository);
  final AuthRepository _repository;

  Future<bool> call(String rfc) =>
      _repository.isRfcAvailable(rfc.trim().toUpperCase());
}

class RevealPinUseCase {
  const RevealPinUseCase(this._repository);
  final AuthRepository _repository;

  Future<String> call({required String password}) =>
      _repository.revealPin(password: password);
}

class RequestPasswordResetUseCase {
  const RequestPasswordResetUseCase(this._repository);
  final AuthRepository _repository;

  Future<({String message, String? maskedEmail})> call({required String email}) =>
      _repository.requestPasswordReset(email: email.trim().toLowerCase());
}

class ResetPasswordUseCase {
  const ResetPasswordUseCase(this._repository);
  final AuthRepository _repository;

  Future<String> call({
    required String email,
    required String otp,
    required String newPassword,
  }) =>
      _repository.resetPassword(
        email: email.trim().toLowerCase(),
        otp: otp.trim(),
        newPassword: newPassword,
      );
}

class GetProfileUseCase {
  const GetProfileUseCase(this._repository);
  final AuthRepository _repository;

  Future<UserProfile> call() => _repository.getProfile();
}

class UpdateProfileUseCase {
  const UpdateProfileUseCase(this._repository);
  final AuthRepository _repository;

  Future<UserProfile> call(UpdateProfileParams params) =>
      _repository.updateProfile(params);
}
