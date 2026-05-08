/// Centralized runtime configuration.
///
/// Resolution order (highest priority first):
///   1. `--dart-define=API_BASE_URL=...` passed to `flutter run` / `flutter build`
///   2. `API_BASE_URL` from the bundled `.env` file (loaded by flutter_dotenv)
///   3. A platform-aware default (10.0.2.2 on Android emulator, localhost otherwise)
///
/// `--dart-define` always wins so CI/release builds can pin the URL without
/// shipping a `.env`.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  AppConfig._();

  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get apiBaseUrl {
    // 1. Compile-time --dart-define.
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;

    // 2. .env file (loaded in main.dart). `dotenv.maybeGet` returns null
    //    if dotenv hasn't been initialized or the key isn't present, so
    //    we don't crash if the asset is missing.
    final fromDotenv = dotenv.maybeGet('API_BASE_URL');
    if (fromDotenv != null && fromDotenv.isNotEmpty) return fromDotenv;

    // 3. Platform-aware default for local development.
    if (kIsWeb) return 'http://localhost:3000';
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:3000';
    } catch (_) {
      // Platform may not be available on web.
    }
    return 'http://localhost:3000';
  }
}
