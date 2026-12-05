import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:package_info_plus/package_info_plus.dart';

import '../config/app_config.dart';
import 'app_update_info.dart';

/// Cek pembaruan Self-Update untuk distribusi APK di luar Play Store.
///
/// Membaca manifest `version.json`, membandingkan `versionCode` integer dengan
/// versi terpasang (dari `PackageManager` lewat `package_info_plus.buildNumber`,
/// bukan nilai yang di-bake saat build yang bisa basi). Hanya menawarkan
/// pembaruan bila server LEBIH BARU. Segala kegagalan jaringan/parse dianggap
/// "tidak ada pembaruan" — manifest yang mati tidak boleh memblokir startup.
class AppUpdateService {
  AppUpdateService._();

  /// Override saat build (opsional):
  /// flutter build apk --dart-define=UPDATE_MANIFEST_URL=https://host/apk/version.json
  static const String _override = String.fromEnvironment('UPDATE_MANIFEST_URL');

  /// URL manifest, diturunkan dari API base: `<origin>/apk/version.json`.
  /// Menghapus tail `api`/`v1` dari base (`/api/v1` -> akar origin).
  static String get manifestUrl {
    if (_override.isNotEmpty) return _override;
    final uri = Uri.tryParse(AppConfig.apiBaseUrl);
    if (uri == null) return '';
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    while (segments.isNotEmpty && (segments.last == 'api' || segments.last == 'v1')) {
      segments.removeLast();
    }
    return uri
        .replace(
          pathSegments: [...segments, 'apk', 'version.json'],
          query: null,
          fragment: null,
        )
        .toString();
  }

  /// Kembalikan `(info, installed)` bila ada pembaruan; `null` bila tidak ada
  /// atau gagal. Tidak pernah melempar.
  static Future<({AppUpdateInfo info, int installed})?> check() async {
    if (kIsWeb) return null; // web tidak punya APK
    final url = manifestUrl;
    if (url.isEmpty) return null;

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final installed = int.tryParse(packageInfo.buildNumber) ?? AppConfig.buildNumber;

      final response = await Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
          // Anti-cache: manifest yang di-cache menyembunyikan rilis baru selama
          // masa cache. Header server `no-store` hanya dipatuhi sebagian klien.
          headers: const {'Cache-Control': 'no-cache', 'Pragma': 'no-cache'},
        ),
      ).get<Map<String, dynamic>>(url);

      final info = AppUpdateInfo.fromJson(response.data);
      if (info.versionCode <= installed) return null;
      if (info.url.isEmpty) return null;

      return (info: info, installed: installed);
    } catch (_) {
      return null;
    }
  }
}