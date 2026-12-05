import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';
import 'app_update_info.dart';

/// Tampilkan dialog pembaruan setelah [AppUpdateService.check] menemukan versi
/// baru. Bila pembaruan wajib (`isMandatory`), dialog tidak bisa ditutup —
/// barrier tap, tombol back, dan tombol "Nanti" semuanya dimatikan.
///
/// Rute unduhan memakai browser (external application): tanpa izin
/// `REQUEST_INSTALL_PACKAGES` dan tanpa `FileProvider`, jadi bisa dikirim
/// sebagai patch untuk pengguna yang sudah ada di lapangan. Browser yang
/// menangani unduhan + serah-terima ke installer.
Future<void> showAppUpdateDialog(
  BuildContext context,
  AppUpdateInfo info, {
  required int installedVersionCode,
}) async {
  final mandatory = info.isMandatory(installedVersionCode);

  await showDialog<void>(
    context: context,
    barrierDismissible: !mandatory,
    builder: (dialogContext) => PopScope(
      canPop: !mandatory,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Pembaruan tersedia',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.midnight),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              info.versionName.isNotEmpty
                  ? 'Versi ${info.versionName} (build ${info.versionCode})'
                  : 'Build ${info.versionCode}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.midnight,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Terpasang: build $installedVersionCode',
              style: const TextStyle(fontSize: 11, color: AppColors.slate),
            ),
            if (info.changelog.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                info.changelog.map((e) => '• $e').join('\n'),
                style: const TextStyle(fontSize: 12.5, height: 1.4),
              ),
            ],
            if (mandatory) ...[
              const SizedBox(height: 12),
              const Text(
                'Pembaruan ini wajib diinstal untuk melanjutkan.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accent,
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (!mandatory)
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Nanti'),
            ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
            onPressed: () async {
              final ok = await launchUrl(
                Uri.parse(info.url),
                mode: LaunchMode.externalApplication,
              );
              if (!ok && dialogContext.mounted) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text('Tidak bisa membuka tautan unduhan:\n${info.url}')),
                );
                return;
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            icon: const Icon(Icons.download, size: 18),
            label: Text(mandatory ? 'Perbarui Sekarang' : 'Unduh'),
          ),
        ],
      ),
    ),
  );
}