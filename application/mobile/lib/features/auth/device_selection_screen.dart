import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_logo.dart';
import 'auth_controller.dart';

/// Ditampilkan setelah login bila merchant memiliki lebih dari satu perangkat.
/// Pengguna memilih gawai mana yang sedang dipakai — ini menentukan identitas
/// perangkat pada nomor order agar dua gawai tak saling tabrak.
class DeviceSelectionScreen extends ConsumerWidget {
  const DeviceSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final devices = auth.pendingDevices;

    return Scaffold(
      backgroundColor: AppColors.midnight,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BrandLogo.full(height: 90, onDark: true),
                  const SizedBox(height: 20),
                  const Text(
                    'Pilih Perangkat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.cloudWhite,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Gawai mana yang sedang Anda pakai? Identitas perangkat '
                    'dipakai agar nomor order tidak bentrok antar gawai.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.cloudWhite.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < devices.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.devices, color: AppColors.midnight),
                            title: Text(
                              devices[i].deviceName.isNotEmpty
                                  ? devices[i].deviceName
                                  : devices[i].deviceCode,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              [
                                devices[i].deviceCode,
                                if (devices[i].outletName.isNotEmpty)
                                  devices[i].outletName,
                              ].join('  •  '),
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.slate),
                            ),
                            trailing: const Icon(Icons.chevron_right, size: 20),
                            onTap: () => ref
                                .read(authControllerProvider.notifier)
                                .completeDeviceSelection(devices[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => ref
                        .read(authControllerProvider.notifier)
                        .cancelDeviceSelection(),
                    child: const Text(
                      'Batal & kembali ke login',
                      style: TextStyle(color: AppColors.cloudWhite),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
