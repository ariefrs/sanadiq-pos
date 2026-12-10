import 'package:flutter_test/flutter_test.dart';
import 'package:sanadiq_pos/core/config/app_config.dart';

void main() {
  group('AppConfig.apiBaseUrl', () {
    // Regresi: build rilis tanpa --dart-define pernah jatuh ke loopback
    // emulator (10.0.2.2:3000) sehingga perangkat asli gagal login.
    test('tanpa override memakai server produksi, bukan loopback emulator', () {
      expect(AppConfig.apiBaseUrl, 'https://sndq.pexita.org/api/v1');
      expect(AppConfig.apiBaseUrl.contains('10.0.2.2'), isFalse);
      expect(AppConfig.apiBaseUrl.contains('localhost'), isFalse);
    });

    test('host diagnostik mengikuti base url', () {
      expect(AppConfig.apiHost, 'sndq.pexita.org');
    });
  });
}