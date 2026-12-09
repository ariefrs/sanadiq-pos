import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  /// Override saat build:
  /// flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api/v1
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return 'http://localhost:3000/api/v1';
    // Emulator Android memetakan host ke 10.0.2.2.
    if (Platform.isAndroid) return 'http://10.0.2.2:3000/api/v1';
    return 'http://localhost:3000/api/v1';
  }

  /// Interval sinkronisasi periodik (aturan: 30 menit).
  static const Duration syncInterval = Duration(minutes: 30);

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Versi aplikasi — samakan dengan `version:` di pubspec.yaml.
  static const String appVersion = '1.0.13';
  static const int buildNumber = 28;

  /// Host yang dipakai, untuk ditampilkan di layar login (diagnosa).
  static String get apiHost {
    final uri = Uri.tryParse(apiBaseUrl);
    return uri?.host.isNotEmpty == true ? uri!.host : apiBaseUrl;
  }
}
