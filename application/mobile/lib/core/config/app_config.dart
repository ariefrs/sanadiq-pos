class AppConfig {
  AppConfig._();

  /// Override saat run/build untuk development lokal:
  ///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1   (emulator)
  ///   flutter run --dart-define=API_BASE_URL=http://localhost:3000/api/v1   (desktop/web)
  ///
  /// Tanpa override, default ke server produksi. Jangan pernah menjadikan
  /// loopback emulator (10.0.2.2) sebagai default — build rilis yang lupa
  /// diberi --dart-define akan menunjuk ke host yang tidak ada di perangkat
  /// asli (bug timeout 401 di login yang pernah terjadi).
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl =>
      _override.isNotEmpty ? _override : 'https://sndq.pexita.org/api/v1';

  /// Interval sinkronisasi periodik (aturan: 30 menit).
  static const Duration syncInterval = Duration(minutes: 30);

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Versi aplikasi — samakan dengan `version:` di pubspec.yaml.
  static const String appVersion = '1.0.18';
  static const int buildNumber = 33;

  /// Host yang dipakai, untuk ditampilkan di layar login (diagnosa).
  static String get apiHost {
    final uri = Uri.tryParse(apiBaseUrl);
    return uri?.host.isNotEmpty == true ? uri!.host : apiBaseUrl;
  }
}
