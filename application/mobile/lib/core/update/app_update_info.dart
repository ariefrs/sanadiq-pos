/// Model metadata rilis aplikasi, dipetakan dari `version.json` yang disajikan
/// server di `<origin>/apk/version.json`.
///
/// `versionCode` adalah kunci pembanding (integer monotonik — BUKAN string
/// `versionName`, karena "1.10" < "1.9" secara leksikal tetapi bukan semantik).
/// `minVersionCode` + `force` menentukan apakah pembaruan wajib diinstal.
///
/// Parsing tidak pernah melempar: field yang hilang/rusak diisi default, sehingga
/// manifest yang buruk tidak pernah menggagalkan jalur startup cek pembaruan.
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.versionName,
    required this.versionCode,
    required this.url,
    this.minVersionCode = 0,
    this.size = 0,
    this.sha256 = '',
    this.changelog = const [],
    this.force = false,
  });

  final String versionName;
  final int versionCode;
  final int minVersionCode;

  /// URL unduhan APK (absolut). Dipakai oleh rute browser (`url_launcher`).
  final String url;

  /// Ukuran APK dalam byte (opsional — untuk ditampilkan, tidak untuk gates).
  final int size;

  /// SHA-256 artefak (opsional; siap dipakai bila rute unduh in-app dipakai).
  final String sha256;

  final List<String> changelog;
  final bool force;

  factory AppUpdateInfo.fromJson(Map<String, dynamic>? json) {
    final data = json ?? const <String, dynamic>{};
    return AppUpdateInfo(
      versionName: (data['versionName'] ?? data['version_name']) as String? ?? '',
      versionCode: _asInt(data['versionCode'] ?? data['version_code']),
      minVersionCode: _asInt(data['minVersionCode'] ?? data['min_version_code']),
      url: (data['url'] as String?) ?? '',
      size: _asInt(data['size']),
      sha256: (data['sha256'] as String?) ?? '',
      changelog: _parseChangelog(data['changelog']),
      force: (data['force'] as bool?) ?? false,
    );
  }

  /// Wajib diperbarui bila `force` = true ATAU versi terpasang di bawah ambang
  /// minimum — ditegakkan di dialog, bukan di pemanggil.
  bool isMandatory(int installedVersionCode) =>
      force || installedVersionCode < minVersionCode;

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static List<String> _parseChangelog(Object? value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    if (value is String && value.trim().isNotEmpty) {
      return value
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
    }
    return const [];
  }
}