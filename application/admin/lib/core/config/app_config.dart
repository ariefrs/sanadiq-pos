/// Konfigurasi aplikasi SNDQ Admin (PWA Super Admin Pexita).
class AppConfig {
  AppConfig._();

  static const String appName = 'SNDQ Admin';
  static const String tagline = 'Solusi Niaga & Qasir';
  static const String company = 'Pexita';

  /// Override saat run/build:
  /// - Absolut: flutter run -d chrome --dart-define=API_BASE_URL=http://192.168.1.10:8080/api/v1
  /// - Relatif (same-origin deploy): --dart-define=API_BASE_URL=/api/v1
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_override.isNotEmpty) {
      // Path relatif (diawali '/') → resolve ke origin browser saat ini.
      if (_override.startsWith('/')) return '${Uri.base.origin}$_override';
      return _override;
    }
    // Dev lokal: backend CI4 di localhost:8080.
    return 'http://localhost:8080/api/v1';
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
}