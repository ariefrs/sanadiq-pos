import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

/// Satu perangkat hasil pemindaian Bluetooth.
class ScannedDevice {
  const ScannedDevice({
    required this.name,
    required this.remoteId,
    required this.rssi,
  });

  final String name;
  final String remoteId;
  final int rssi;
}

/// Pemindai perangkat Bluetooth (BLE) untuk menambahkan printer.
class BluetoothScanner extends StatefulWidget {
  const BluetoothScanner({super.key});

  @override
  State<BluetoothScanner> createState() => _BluetoothScannerState();
}

class _BluetoothScannerState extends State<BluetoothScanner> {
  final Map<String, ScannedDevice> _found = {};
  StreamSubscription<List<ScanResult>>? _sub;
  bool _scanning = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startScan();
  }

  @override
  void dispose() {
    _sub?.cancel();
    FlutterBluePlus.stopScan();
    super.dispose();
  }

  Future<void> _startScan() async {
    setState(() {
      _error = null;
      _scanning = true;
      _found.clear();
    });

    try {
      // Android 12+ memerlukan izin runtime; iOS memakai dialog sistem.
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ].request();

      final denied = statuses.entries
          .where((e) => e.value.isDenied || e.value.isPermanentlyDenied)
          .map((e) => e.key.toString().split('.').last);

      if (denied.isNotEmpty) {
        setState(() {
          _scanning = false;
          _error = 'Izin Bluetooth ditolak (${denied.join(', ')}). '
              'Aktifkan di Pengaturan aplikasi.';
        });
        return;
      }

      if (await FlutterBluePlus.adapterState.first != BluetoothAdapterState.on) {
        await FlutterBluePlus.turnOn();
      }

      _sub?.cancel();
      _sub = FlutterBluePlus.scanResults.listen((results) {
        if (!mounted) return;
        setState(() {
          for (final r in results) {
            final name = r.device.platformName.isNotEmpty
                ? r.device.platformName
                : (r.advertisementData.advName.isNotEmpty
                    ? r.advertisementData.advName
                    : 'Tanpa nama');
            _found[r.device.remoteId.str] = ScannedDevice(
              name: name,
              remoteId: r.device.remoteId.str,
              rssi: r.rssi,
            );
          }
        });
      });

      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));
      if (mounted) setState(() => _scanning = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _error = 'Pemindaian gagal: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final devices = _found.values.toList()..sort((a, b) => b.rssi.compareTo(a.rssi));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.bluetooth_searching, color: AppColors.midnight),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Pilih printer Bluetooth',
                style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.midnight),
              ),
            ),
            IconButton(
              onPressed: _scanning ? null : _startScan,
              icon: const Icon(Icons.refresh),
              tooltip: 'Pindai ulang',
            ),
          ],
        ),
        if (_scanning)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Row(
              children: [
                SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 10),
                Text('Memindai perangkat…', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              _error!,
              style: const TextStyle(fontSize: 12, color: AppColors.error),
            ),
          ),
        SizedBox(
          height: 260,
          child: devices.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada perangkat terdeteksi.',
                    style: TextStyle(fontSize: 12, color: AppColors.slate),
                  ),
                )
              : ListView.separated(
                  itemCount: devices.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final d = devices[index];
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.print_outlined, color: AppColors.slate),
                      title: Text(d.name, style: const TextStyle(fontSize: 13)),
                      subtitle: Text(
                        '${d.remoteId} · ${d.rssi} dBm',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: const Icon(Icons.add_circle_outline, color: AppColors.mintDark),
                      onTap: () => Navigator.pop(context, d),
                    );
                  },
                ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Catatan: sebagian printer thermal memakai Bluetooth Classic (SPP), '
          'bukan BLE. Jika printer tidak muncul, tambahkan melalui menu LAN '
          'atau hubungkan lewat aplikasi bawaan printer.',
          style: TextStyle(fontSize: 11, color: AppColors.slate, height: 1.35),
        ),
      ],
    );
  }
}
