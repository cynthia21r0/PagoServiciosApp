import '../entities/auth_entities.dart';

abstract class AuthRepository {
  Future<LoginChallenge> login({
    required String email,
    required String password,
  });

  Future<AuthSession> validate2fa({
    required String email,
    required String otp,
    required String preAuthToken,
    bool forceClosePreviousSession = false,
  });

  Future<String> resendEmailOtp({
    required String email,
    required String preAuthToken,
  });

  Future<AuthSession?> verifyCurrentSession();

  Future<void> logout();

  Future<bool> isEmailAvailable(String email);

  Future<bool> isCurpAvailable(String curp);

  Future<bool> isRfcAvailable(String rfc);

  Future<RegistrationResult> register(RegisterParams params);

  Future<String> requestPinOtp();

  Future<String> changePinSecure({
    required String password,
    required String otp,
    required String newPin,
  });

  Future<String> revealPin({required String password});

  Future<({String message, String? maskedEmail})> requestPasswordReset({
    required String email,
  });

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  });

  Future<UserProfile> getProfile();

  Future<UserProfile> updateProfile(UpdateProfileParams params);
}
