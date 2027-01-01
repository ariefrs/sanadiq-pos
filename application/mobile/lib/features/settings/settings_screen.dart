import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/config/app_config.dart';
import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/update/app_update_dialog.dart';
import '../../core/update/app_update_service.dart';
import 'bluetooth_scanner.dart';
import 'printer_service.dart';
import 'merchant_settings_screen.dart';
import 'devices_screen.dart';
import 'profile_screen.dart';
import 'receipt_template_screen.dart';
import '../reports/reports_screen.dart';

final printersProvider = FutureProvider.autoDispose<List<LocalPrinter>>((ref) async {
  return ref.watch(databaseProvider).allPrinters();
});

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  PackageInfo? _info;
  bool _checkingUpdate = false;
  String? _avatarUrl;
  String? _logoUrl;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _info = info);
    });
    _loadAvatar();
  }

  /// Muat foto profil & logo merchant untuk ditampilkan di daftar.
  Future<void> _loadAvatar() async {
    try {
      final api = ref.read(apiClientProvider);
      final me = await api.get('/auth/me');
      String? logo;
      if ((me['merchant_id'] as int?) != null) {
        try {
          final merchant = await api.get('/merchants/me');
          logo = merchant['logo'] as String?;
        } catch (_) {
          // kasir tidak punya akses /merchants/me
        }
      }
      if (!mounted) return;
      setState(() {
        _avatarUrl = me['user_image'] as String?;
        _logoUrl = logo;
      });
    } catch (_) {
      // offline: biarkan kosong
    }
  }

  static String _absoluteUrl(String path) {
    if (path.startsWith('http')) return path;
    final base = Uri.parse(AppConfig.apiBaseUrl);
    return '${base.origin}$path';
  }

  // ---------------- Cek pembaruan ----------------

  Future<void> _checkUpdate() async {
    setState(() => _checkingUpdate = true);
    try {
      final result = await AppUpdateService.check();
      if (!mounted) return;

      if (result == null) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Aplikasi sudah terbaru'),
            content: Text(
              'Versi terpasang: ${_info?.version ?? AppConfig.appVersion} '
              '(build ${_info?.buildNumber ?? AppConfig.buildNumber})',
            ),
            actions: [
              FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
            ],
          ),
        );
        return;
      }

      await showAppUpdateDialog(
        context,
        result.info,
        installedVersionCode: result.installed,
      );
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  // ---------------- Tambah printer ----------------

  Future<void> _addPrinter() async {
    final type = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.cloudWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tambah Printer',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.midnight),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.bluetooth, color: AppColors.midnight),
                title: const Text('Printer Bluetooth'),
                subtitle: const Text('Pindai perangkat BLE di sekitar'),
                onTap: () => Navigator.pop(context, 'bluetooth'),
              ),
              ListTile(
                leading: const Icon(Icons.lan_outlined, color: AppColors.midnight),
                title: const Text('Printer LAN / Wi-Fi'),
                subtitle: const Text('Alamat IP dan port (umumnya 9100)'),
                onTap: () => Navigator.pop(context, 'lan'),
              ),
            ],
          ),
        ),
      ),
    );

    if (type == 'bluetooth') {
      await _addBluetoothPrinter();
    } else if (type == 'lan') {
      await _addLanPrinter();
    }
  }

  Future<void> _addBluetoothPrinter() async {
    final device = await showDialog<ScannedDevice>(
      context: context,
      builder: (context) => AlertDialog(
        content: const SizedBox(width: 340, child: BluetoothScanner()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
        ],
      ),
    );
    if (device == null) return;

    await ref.read(databaseProvider).addPrinter(
          LocalPrintersCompanion.insert(
            name: device.name,
            type: 'bluetooth',
            address: device.remoteId,
            isDefault: const Value(false),
          ),
        );
    ref.invalidate(printersProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Printer "${device.name}" ditambahkan.')),
      );
    }
  }

  Future<void> _addLanPrinter() async {
    final hostController = TextEditingController();
    final portController = TextEditingController(text: '9100');
    final nameController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String? testResult;
    bool testing = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Printer LAN'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nama printer'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: hostController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Alamat IP',
                    hintText: '192.168.1.50',
                  ),
                  validator: (v) {
                    final value = (v ?? '').trim();
                    if (value.isEmpty) return 'IP wajib diisi';
                    if (!RegExp(r'^[0-9a-zA-Z.\-]+$').hasMatch(value)) return 'Format IP tidak valid';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: portController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Port'),
                  validator: (v) {
                    final value = int.tryParse(v ?? '');
                    if (value == null || value < 1 || value > 65535) return 'Port 1-65535';
                    return null;
                  },
                ),
                if (testResult != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    testResult!,
                    style: TextStyle(
                      fontSize: 12,
                      color: testResult!.startsWith('Terhubung')
                          ? AppColors.mintDark
                          : AppColors.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: testing
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setDialogState(() {
                        testing = true;
                        testResult = null;
                      });
                      final result = await PrinterService.testLan(
                        hostController.text.trim(),
                        int.parse(portController.text),
                      );
                      setDialogState(() {
                        testing = false;
                        testResult = result.message;
                      });
                    },
              child: Text(testing ? 'Menguji…' : 'Tes Koneksi'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;

    await ref.read(databaseProvider).addPrinter(
          LocalPrintersCompanion.insert(
            name: nameController.text.trim(),
            type: 'lan',
            address: hostController.text.trim(),
            port: Value(int.parse(portController.text)),
            isDefault: const Value(false),
          ),
        );
    ref.invalidate(printersProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Printer LAN ditambahkan.')),
      );
    }
  }

  Future<void> _testPrinter(LocalPrinter printer) async {
    if (printer.type != 'lan') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cetak uji hanya tersedia untuk printer LAN pada versi ini.'),
        ),
      );
      return;
    }

    final result = await PrinterService.printTestLan(printer.address, printer.port);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final printers = ref.watch(printersProvider);
    final auth = ref.watch(authControllerProvider);
    final isOwner = (auth.user?['role_id'] as int? ?? 3) == 2;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ---------------- Profil pengguna ----------------
          const _SectionTitle('Profil Pengguna'),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.surfaceMuted,
                backgroundImage: _avatarUrl == null
                    ? null
                    : NetworkImage(_absoluteUrl(_avatarUrl!)),
                child: _avatarUrl == null
                    ? const Icon(Icons.person, size: 20, color: AppColors.slate)
                    : null,
              ),
              title: Text(
                (auth.user?['name'] as String?) ?? 'Pengguna',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${auth.user?['email'] ?? ''} · ${isOwner ? 'Owner' : 'Kasir'}',
                style: const TextStyle(fontSize: 10.5),
              ),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
                );
                _loadAvatar();
              },
            ),
          ),
          const SizedBox(height: 20),

          // ---------------- Merchant ----------------
          if (isOwner) ...[
            const _SectionTitle('Merchant'),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        image: _logoUrl == null
                            ? null
                            : DecorationImage(
                                image: NetworkImage(_absoluteUrl(_logoUrl!)),
                                fit: BoxFit.cover,
                              ),
                      ),
                      child: _logoUrl == null
                          ? const Icon(Icons.storefront, size: 20, color: AppColors.slate)
                          : null,
                    ),
                    title: Text(
                      (auth.merchant?['name'] as String?) ?? 'Merchant',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Nama, logo, alamat & kontak',
                      style: TextStyle(fontSize: 10.5),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const MerchantSettingsScreen()),
                      );
                      _loadAvatar();
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.devices, color: AppColors.midnight),
                    title: const Text('Perangkat Kasir',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    subtitle: const Text(
                      'Kelola gawai kasir (tambah perangkat)',
                      style: TextStyle(fontSize: 10.5),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const DevicesScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          const _SectionTitle('Aplikasi'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppColors.slate, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Versi ${_info?.version ?? AppConfig.appVersion} '
                          '(build ${_info?.buildNumber ?? AppConfig.buildNumber})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.midnight,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Server aplikasi terhubung',
                    style: const TextStyle(fontSize: 11, color: AppColors.slate),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _checkingUpdate ? null : _checkUpdate,
                      icon: _checkingUpdate
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.system_update_alt),
                      label: Text(_checkingUpdate ? 'Memeriksa…' : 'Cek Pembaruan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const _SectionTitle('Printer'),
              const Spacer(),
              TextButton.icon(
                onPressed: _addPrinter,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah'),
              ),
            ],
          ),
          printers.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, __) => Text('$e'),
            data: (list) {
              if (list.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Belum ada printer. Tambahkan printer Bluetooth atau LAN '
                      'untuk mencetak struk.',
                      style: TextStyle(fontSize: 12, color: AppColors.slate, height: 1.4),
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final printer in list)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(
                          printer.type == 'bluetooth' ? Icons.bluetooth : Icons.lan_outlined,
                          color: AppColors.midnight,
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                printer.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (printer.isDefault) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.mint,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'utama',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.onAccent,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          printer.type == 'lan'
                              ? '${printer.address}:${printer.port}'
                              : printer.address,
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            final db = ref.read(databaseProvider);
                            switch (action) {
                              case 'test':
                                await _testPrinter(printer);
                              case 'default':
                                await db.setDefaultPrinter(printer.id);
                                ref.invalidate(printersProvider);
                              case 'delete':
                                await db.deletePrinter(printer.id);
                                ref.invalidate(printersProvider);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(value: 'test', child: Text('Cetak uji')),
                            if (!printer.isDefault)
                              const PopupMenuItem(value: 'default', child: Text('Jadikan utama')),
                            const PopupMenuItem(value: 'delete', child: Text('Hapus')),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          const _SectionTitle('Menu'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.insights_outlined, color: AppColors.midnight),
                  title: const Text('Laporan Penjualan', style: TextStyle(fontSize: 13)),
                  trailing: const Icon(Icons.chevron_right, size: 18),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const ReportsScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined, color: AppColors.midnight),
                  title: const Text('Template Struk', style: TextStyle(fontSize: 13)),
                  subtitle: const Text(
                    'Logo, header, tipografi & footer',
                    style: TextStyle(fontSize: 10.5),
                  ),
                  trailing: const Icon(Icons.chevron_right, size: 18),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const ReceiptTemplateScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _SectionTitle('Akun'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.devices_other_outlined, color: AppColors.slate),
                  title: const Text('Keluar dari semua perangkat',
                      style: TextStyle(fontSize: 13)),
                  subtitle: const Text('Akhiri sesi di semua perangkat lain',
                      style: TextStyle(fontSize: 11, color: AppColors.slate)),
                  onTap: _confirmLogoutAll,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.error),
                  title: const Text('Keluar', style: TextStyle(fontSize: 13)),
                  onTap: () => ref.read(authControllerProvider.notifier).logout(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogoutAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari semua perangkat?'),
        content: const Text(
            'Sesi di semua perangkat (termasuk perangkat ini) akan diakhiri. '
            'Anda perlu masuk kembali.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ya, lanjutkan')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref.read(authControllerProvider.notifier).logoutAll();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Gagal menghubungi server. Periksa koneksi Anda.')),
      );
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.midnight),
    );
  }
}
