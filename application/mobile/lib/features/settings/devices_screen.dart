import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

/// Data gabungan outlet + perangkat untuk layar kelola perangkat.
class _DeviceRow {
  const _DeviceRow({
    required this.outletId,
    required this.outletCode,
    required this.outletName,
    required this.deviceId,
    required this.deviceCode,
    required this.deviceName,
  });

  final int outletId;
  final String outletCode;
  final String outletName;
  final int deviceId;
  final String deviceCode;
  final String deviceName;
}

final _devicesProvider = FutureProvider.autoDispose<List<_DeviceRow>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final outletsRes = await api.get('/outlets');
  final outlets = (outletsRes['data'] as List<dynamic>? ?? const [])
      .cast<Map<String, dynamic>>();
  final devicesRes = await api.get('/devices');
  final devices = (devicesRes['data'] as List<dynamic>? ?? const [])
      .cast<Map<String, dynamic>>();

  final rows = <_DeviceRow>[];
  for (final d in devices) {
    final outletId = (d['outlet_id'] as num?)?.toInt() ?? 0;
    Map<String, dynamic>? outlet;
    for (final o in outlets) {
      if ((o['id'] as num?)?.toInt() == outletId) {
        outlet = o;
        break;
      }
    }
    rows.add(_DeviceRow(
      outletId: outletId,
      outletCode: (outlet?['outlet_code'] as String?) ?? '',
      outletName: (outlet?['nama_outlet'] as String?) ?? '',
      deviceId: (d['id'] as num?)?.toInt() ?? 0,
      deviceCode: (d['device_code'] as String?) ?? '',
      deviceName: (d['device_name'] as String?) ?? '',
    ));
  }
  return rows;
});

class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devices = ref.watch(_devicesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Perangkat Kasir')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDevice(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Perangkat'),
      ),
      body: devices.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(child: Text('$e', textAlign: TextAlign.center)),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada perangkat. Tambahkan perangkat untuk tiap gawai kasir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.slate),
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (ctx, i) {
              final d = list[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.devices, color: AppColors.midnight),
                  title: Text(
                    d.deviceName.isNotEmpty ? d.deviceName : d.deviceCode,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      d.deviceCode,
                      if (d.outletName.isNotEmpty) d.outletName,
                    ].join('  •  '),
                    style: const TextStyle(fontSize: 12, color: AppColors.slate),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showAddDevice(BuildContext context, WidgetRef ref) async {
    final outlets = await _fetchOutlets(ref);
    if (!context.mounted) return;

    final nameCtrl = TextEditingController();
    int? selectedOutletId;
    if (outlets.isNotEmpty) selectedOutletId = outlets.first.$1;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Tambah Perangkat'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (outlets.isNotEmpty)
                DropdownButtonFormField<int>(
                  initialValue: selectedOutletId,
                  decoration: const InputDecoration(labelText: 'Outlet'),
                  items: [
                    for (final o in outlets)
                      DropdownMenuItem(value: o.$1, child: Text(o.$2)),
                  ],
                  onChanged: (v) => setState(() => selectedOutletId = v),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama perangkat',
                  hintText: 'Mis. Kasir Meja 2',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty || selectedOutletId == null) return;
                Navigator.pop(ctx);
                await _createDevice(ref, selectedOutletId!, name, context);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
  }

  Future<List<(int, String)>> _fetchOutlets(WidgetRef ref) async {
    try {
      final res = await ref.read(apiClientProvider).get('/outlets');
      return (res['data'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map((o) => (
                (o['id'] as num?)?.toInt() ?? 0,
                (o['nama_outlet'] as String?) ?? 'Outlet',
              ))
          .where((o) => o.$1 > 0)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _createDevice(
      WidgetRef ref, int outletId, String name, BuildContext context) async {
    try {
      await ref.read(apiClientProvider).post('/devices', data: {
        'outlet_id': outletId,
        'device_name': name,
      });
      ref.invalidate(_devicesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perangkat ditambahkan.')),
        );
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menambah: $e')),
        );
      }
    }
  }
}
