import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConfig {
  AppConfig._();

  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const String _definedBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const String postaliaApiUrl = String.fromEnvironment(
    'POSTALIA_API_URL',
    defaultValue: 'https://postalia.com.mx/api/codigos-postales',
  );

  static const String postaliaApiKey = String.fromEnvironment(
    'POSTALIA_API_KEY',
    defaultValue: '230|bTtmlBGQrmaHUo2kvlsinwDzt7ChFRFwHHuWes8Lc984830e',
  );

  static String get apiBaseUrl {
    if (_definedBaseUrl.isNotEmpty) {
      return _definedBaseUrl.endsWith('/')
          ? _definedBaseUrl.substring(0, _definedBaseUrl.length - 1)
          : _definedBaseUrl;
    }
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8081';
    }
    return 'http://localhost:8081';
  }

  static bool get isProduction => appEnv.toLowerCase() == 'production';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 25);
  static const Duration sendTimeout = Duration(seconds: 15);
  static const Duration catalogCacheTtl = Duration(minutes: 10);
  static const double minOpenAmount = 1.00;
  static const double maxOpenAmount = 10000.00;
  static const int otpCooldownSeconds = 60;
}
