import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

abstract class TokenStorage {
  Future<String?> getAccessToken();
  Future<void> saveAccessToken(String token);
  Future<String?> getUserEmail();
  Future<void> saveUserEmail(String email);
  Future<String> getOrCreateDeviceId();
  Future<String?> getThemeMode();
  Future<void> saveThemeMode(String mode);
  Future<void> clearSession();
}

class SecureStorageService implements TokenStorage {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
            );

  static const String _keyAccessToken = 'gp_access_token';
  static const String _keyUserEmail = 'gp_user_email';
  static const String _keyDeviceId = 'gp_device_id';
  static const String _keyThemeMode = 'gp_theme_mode';

  final FlutterSecureStorage _storage;
  final Uuid _uuid = const Uuid();
  String? _cachedDeviceId;

  @override
  Future<String?> getAccessToken() => _storage.read(key: _keyAccessToken);

  @override
  Future<void> saveAccessToken(String token) =>
      _storage.write(key: _keyAccessToken, value: token);

  @override
  Future<String?> getUserEmail() => _storage.read(key: _keyUserEmail);

  @override
  Future<void> saveUserEmail(String email) =>
      _storage.write(key: _keyUserEmail, value: email);

  @override
  Future<String> getOrCreateDeviceId() async {
    if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
      return _cachedDeviceId!;
    }
    final existing = await _storage.read(key: _keyDeviceId);
    if (existing != null && existing.isNotEmpty) {
      _cachedDeviceId = existing;
      return existing;
    }
    final generated = 'mobile-${_uuid.v4()}';
    await _storage.write(key: _keyDeviceId, value: generated);
    _cachedDeviceId = generated;
    return generated;
  }

  @override
  Future<String?> getThemeMode() => _storage.read(key: _keyThemeMode);

  @override
  Future<void> saveThemeMode(String mode) =>
      _storage.write(key: _keyThemeMode, value: mode);

  @override
  Future<void> clearSession() async {
    await _storage.delete(key: _keyAccessToken);
    await _storage.delete(key: _keyUserEmail);
  }
}
