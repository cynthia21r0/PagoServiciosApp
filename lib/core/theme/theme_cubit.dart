import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            ),
        super(ThemeMode.light);

  static const String _keyTheme = 'gp_theme';
  final FlutterSecureStorage _storage;

  bool get isDark => state == ThemeMode.dark;

  Future<void> loadSavedTheme() async {
    try {
      final saved = await _storage.read(key: _keyTheme);
      if (saved == 'dark') {
        emit(ThemeMode.dark);
      } else if (saved == 'light') {
        emit(ThemeMode.light);
      }
    } catch (_) {
      // Ignore storage errors in tests or unsupported environments.
    }
  }

  Future<void> toggleTheme() async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    emit(next);
    try {
      await _storage.write(
        key: _keyTheme,
        value: next == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Ignore storage errors in tests.
    }
  }

  Future<void> setTheme(ThemeMode mode) async {
    emit(mode);
    try {
      await _storage.write(
        key: _keyTheme,
        value: mode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Ignore storage errors in tests.
    }
  }
}
