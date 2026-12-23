import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/database/app_database.dart';
import '../../core/config/app_config.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/escpos_image.dart';
import '../settings/receipt_template_screen.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

/// Pratinjau cetak thermal + aksi cetak (Bluetooth/LAN).
class PrintPreviewScreen extends ConsumerStatefulWidget {
  const PrintPreviewScreen({
    super.key,
    required this.orderNo,
    required this.items,
    required this.total,
    this.queueNumber,
    this.cashierName,
    this.customerName,
    this.outletName,
  });

  final String orderNo;
  final List<Map<String, dynamic>> items;
  final double total;
  final String? queueNumber;
  final String? cashierName;
  final String? customerName;

  /// Nama outlet — dipakai sebagai fallback bila template tidak diisi.
  final String? outletName;

  @override
  ConsumerState<PrintPreviewScreen> createState() => _PrintPreviewScreenState();
}

class _PrintPreviewScreenState extends ConsumerState<PrintPreviewScreen> {
  bool _busy = false;

  /// Template struk tersimpan (header gerai, alamat, pesan penutup).
  ReceiptTemplate get _template =>
      ref.read(receiptTemplateProvider).valueOrNull ?? const ReceiptTemplate();

  /// Profil merchant: sumber NPWP & alamat gerai terpusat.
  Map<String, dynamic>? _merchant;

  @override
  void initState() {
    super.initState();
    ref.read(apiClientProvider).get('/merchants/me').then((data) {
      if (mounted) setState(() => _merchant = data);
    }).catchError((_) {});
  }

  String get _merchantNpwp => (_merchant?['npwp'] as String?) ?? '';

  /// URL absolut logo merchant untuk header pratinjau struk.
  String? get _merchantLogo {
    final logo = (_merchant?['logo'] as String?) ?? '';
    if (logo.isEmpty) return null;
    if (logo.startsWith('http')) return logo;
    return '${Uri.parse(AppConfig.apiBaseUrl).origin}$logo';
  }

  String get _merchantAddress {
    final parts = [
      (_merchant?['address'] as String?) ?? '',
      if ((_merchant?['city'] as String?)?.isNotEmpty ?? false)
        (_merchant?['city'] as String?)!,
      if ((_merchant?['phone'] as String?)?.isNotEmpty ?? false)
        'Telp ${_merchant?['phone']}',
    ].where((p) => p.isNotEmpty).toList();
    return parts.join(', ');
  }

  /// Nama gerai di header: dari template, fallback ke nama outlet.
  String get _headerName {
    final t = _template;
    if (t.header1.isNotEmpty) return t.header1;
    return widget.outletName ?? '';
  }

  Future<void> _print({required bool kitchenOnly}) async {
    setState(() => _busy = true);
    try {
      final printers = await ref.read(databaseProvider).allPrinters();
      if (printers.isEmpty) {
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Printer belum tersedia'),
            content: const Text(
              'Belum ada printer terdaftar. Tambahkan printer Bluetooth atau LAN '
              'di Pengaturan → Printer terlebih dahulu.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
        return;
      }

      final printer = printers.firstWhere((p) => p.isDefault, orElse: () => printers.first);
      final payload = await _buildPayload(kitchenOnly: kitchenOnly);

      if (printer.type == 'bluetooth') {
        // Android 12+ wajib izin runtime sebelum koneksi BLE.
        final statuses = await [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
        ].request();
        final denied = statuses.values.any((s) => s.isDenied || s.isPermanentlyDenied);
        if (denied) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Izin Bluetooth ditolak. Aktifkan di Pengaturan aplikasi.'),
            ),
          );
          return;
        }
        await _printBluetooth(printer, payload);
      } else {
        await _printLan(printer, payload);
      }

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => PrintSuccessDialog(
          printerName: printer.name,
          orderNo: widget.orderNo,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencetak: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Cetak via printer LAN: koneksi TCP mentah ke host:port (umumnya 9100).
  Future<void> _printLan(LocalPrinter printer, List<int> payload) async {
    final socket = await Socket.connect(
      printer.address,
      printer.port,
      timeout: const Duration(seconds: 5),
    );
    socket.add(payload);
    await socket.flush();
    await socket.close();
    socket.destroy();
  }

  /// Cetak via printer Bluetooth (BLE): kirim perintah ESC/POS per chunk.
  Future<void> _printBluetooth(LocalPrinter printer, List<int> payload) async {
    final device = BluetoothDevice.fromId(printer.address);
    await device.connect(timeout: const Duration(seconds: 10));
    try {
      final services = await device.discoverServices();
      BluetoothCharacteristic? writeChar;
      for (final service in services) {
        for (final characteristic in service.characteristics) {
          final canWrite =
              characteristic.properties.write || characteristic.properties.writeWithoutResponse;
          if (canWrite) {
            writeChar = characteristic;
            break;
          }
        }
        if (writeChar != null) break;
      }
      if (writeChar == null) {
        throw 'Karakteristik write tidak ditemukan di ${printer.name}. '
            'Pastikan printer dalam mode terbuka (pairing selesai).';
      }

      // BLE MTU biasanya 20-512 — kirim bertahap agar tidak terpotong.
      for (var i = 0; i < payload.length; i += 180) {
        final end = (i + 180).clamp(0, payload.length);
        await writeChar.write(payload.sublist(i, end), withoutResponse: false);
      }
    } finally {
      await device.disconnect();
    }
  }

  /// Rakit payload ESC/POS lengkap: init + logo raster (terpusat) + teks struk
  /// dengan alignment per-bagian + feed & potong kertas.
  Future<List<int>> _buildPayload({required bool kitchenOnly}) async {
    final payload = <int>[
      0x1B, 0x40, // ESC @ — reset printer
    ];

    // Logo merchant di header (hanya struk pelanggan, bukan tiket dapur).
    // Raster sudah terpusat (left-padding di encoder), tak butuh alignment teks.
    if (!kitchenOnly && _template.printLogo && _merchantLogo != null) {
      final raster = await _downloadRaster(_merchantLogo!);
      if (raster.isNotEmpty) {
        payload.addAll(raster);
        payload.add(0x0A); // pindah baris setelah gambar
      }
    }

    payload.addAll(_buildTextBytes(kitchenOnly: kitchenOnly));
    payload.addAll([0x0A, 0x0A, 0x0A, 0x1D, 0x56, 0x00]); // feed & cut
    return payload;
  }

  /// Unduh gambar logo lalu ubah jadi raster ESC/POS; kosong bila gagal.
  Future<List<int>> _downloadRaster(String url) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode != 200) return const <int>[];

      final builder = BytesBuilder(copy: false);
      await for (final chunk in response) {
        builder.add(chunk);
      }
      final bytes = builder.takeBytes();
      if (bytes.isEmpty) return const <int>[];
      return EscPosImageEncoder.encode(bytes);
    } catch (_) {
      return const <int>[];
    } finally {
      client.close();
    }
  }

  /// Susun teks struk sebagai byte ESC/POS, dengan alignment per bagian:
  /// header (logo + nama gerai + slogan) rata tengah, item rata kiri dengan
  /// harga rata kanan, footer kembali rata tengah.
  List<int> _buildTextBytes({required bool kitchenOnly}) {
    final t = ref.read(receiptTemplateProvider).valueOrNull ?? const ReceiptTemplate();
    final storeName = (t.header1.isNotEmpty)
        ? t.header1
        : (widget.outletName ?? 'SNDQ');

    const esc = 0x1B;
    const a = 0x61;
    final alignCenter = <int>[esc, a, 0x01];
    final alignLeft = <int>[esc, a, 0x00];

    final out = BytesBuilder(copy: false);
    void line(String s) {
      out.add(s.codeUnits);
      out.add(<int>[0x0A]);
    }

    // Lebar 58mm font A = 32 kolom (sama dengan panjang garis pembatas).
    String justify(String left, String right, {int width = 32}) {
      final pad = width - left.length - right.length;
      if (pad <= 1) return '$left $right';
      return left + (' ' * pad) + right;
    }

    if (kitchenOnly) {
      out.add(alignCenter);
      line('TIKET DAPUR');
      line('--------------------------------');
    } else {
      // Header struk: nama gerai + slogan, keduanya rata tengah.
      // Logo dicetak terpisah di _buildPayload. Slogan (`header2`) DI SINI
      // (di bawah nama gerai), BUKAN di footer.
      out.add(alignCenter);
      line(storeName);
      if (t.header2.isNotEmpty) line(t.header2);
      line('--------------------------------');
    }

    // Meta transaksi + item: rata kiri; harga rata kanan pada baris yang sama.
    out.add(alignLeft);
    line('No: ${widget.orderNo}');
    if (t.showCashierName && (widget.cashierName?.isNotEmpty ?? false)) {
      line('Kasir: ${widget.cashierName}');
    }
    if (t.showQueueNumber && (widget.queueNumber?.isNotEmpty ?? false)) {
      line('Antrean: ${widget.queueNumber}');
    }
    if (t.showCustomerName && (widget.customerName?.isNotEmpty ?? false)) {
      line('Pelanggan: ${widget.customerName}');
    }
    line('--------------------------------');
    for (final item in widget.items) {
      final qtyName = '${item['qty']}x ${item['nama_product']}';
      final note = item['keterangan'] as String?;
      if (kitchenOnly) {
        line(qtyName);
      } else {
        final price = _currency.format((item['total_details'] as num?)?.toDouble() ?? 0);
        line(justify(qtyName, price));
      }
      if (note != null && note.isNotEmpty) line('  - $note');
    }
    line('--------------------------------');
    if (!kitchenOnly) {
      line(justify('TOTAL', _currency.format(widget.total)));
      line('--------------------------------');
      // Footer gerai & pesan penutup: rata tengah. Alamat fallback dari profil
      // merchant; NPWP selalu dari profil merchant (terpusat).
      out.add(alignCenter);
      if (t.address.isNotEmpty) {
        line(t.address);
      } else if (_merchantAddress.isNotEmpty) {
        line(_merchantAddress);
      }
      if (t.showNpwp && _merchantNpwp.isNotEmpty) {
        line('NPWP: $_merchantNpwp');
      }
      if (t.footerMessage.isNotEmpty) line(t.footerMessage);
    }
    return out.takeBytes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pratinjau Cetak')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NO. STRUK: ${widget.orderNo}',
                  style: const TextStyle(fontSize: 9.5, fontFamily: 'monospace'),
                ),
                if (_template.showCashierName && (widget.cashierName?.isNotEmpty ?? false))
                  Text(
                    'KASIR: ${widget.cashierName}',
                    style: const TextStyle(fontSize: 9.5, fontFamily: 'monospace'),
                  ),
                if (_template.showQueueNumber && (widget.queueNumber?.isNotEmpty ?? false))
                  Text(
                    'ANTREAN: ${widget.queueNumber}',
                    style: const TextStyle(fontSize: 9.5, fontFamily: 'monospace'),
                  ),
                if (_template.showCustomerName && (widget.customerName?.isNotEmpty ?? false))
                  Text(
                    'PELANGGAN: ${widget.customerName}',
                    style: const TextStyle(fontSize: 9.5, fontFamily: 'monospace'),
                  ),
                const SizedBox(height: 6),
                // Logo merchant di header (bila "Cetak logo" aktif).
                if (_template.printLogo && _merchantLogo != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Image.network(
                      _merchantLogo!,
                      height: 44,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                // Header dari template (sama seperti yang dicetak).
                if (_headerName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      _headerName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                if (_template.header2.isNotEmpty)
                  Text(
                    _template.header2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 9, fontFamily: 'monospace'),
                  ),
                if (_template.address.isNotEmpty || _merchantAddress.isNotEmpty)
                  Text(
                    _template.address.isNotEmpty ? _template.address : _merchantAddress,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 8.5,
                      fontFamily: 'monospace',
                      color: AppColors.slate,
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  '--------------------------------',
                  style: TextStyle(
                    fontSize: 9,
                    fontFamily: 'monospace',
                    color: AppColors.border,
                  ),
                ),
                for (final item in widget.items)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item['qty']}x ${item['nama_product']}',
                                style: const TextStyle(fontSize: 10, fontFamily: 'monospace'),
                              ),
                            ),
                            Text(
                              _currency.format(
                                (item['total_details'] as num?)?.toDouble() ?? 0,
                              ),
                              style: const TextStyle(fontSize: 10, fontFamily: 'monospace'),
                            ),
                          ],
                        ),
                        if ((item['keterangan'] as String?)?.isNotEmpty ?? false)
                          Text(
                            '- ${item['keterangan']}',
                            style: const TextStyle(
                              fontSize: 9,
                              fontFamily: 'monospace',
                              color: AppColors.slate,
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  '--------------------------------',
                  style: TextStyle(
                    fontSize: 9,
                    fontFamily: 'monospace',
                    color: AppColors.border,
                  ),
                ),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'TOTAL',
                        style: TextStyle(
                          fontSize: 10,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      _currency.format(widget.total),
                      style: const TextStyle(
                        fontSize: 10,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                if (_template.footerMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _template.footerMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 9, fontFamily: 'monospace'),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : () => _print(kitchenOnly: false),
            icon: _busy
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.midnight),
                  )
                : const Icon(Icons.print),
            label: Text(_busy ? 'Mencetak…' : 'Cetak Sekarang'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _print(kitchenOnly: true),
            icon: const Icon(Icons.restaurant_menu, size: 17),
            label: const Text('Tiket Dapur Saja', style: TextStyle(fontSize: 12)),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Perintah feed kertas dikirim.')),
                    );
                    _print(kitchenOnly: false);
                  },
            icon: const Icon(Icons.arrow_downward, size: 17),
            label: const Text('Tes Feed Kertas', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

/// Dialog notifikasi sukses cetak.
class PrintSuccessDialog extends StatelessWidget {
  const PrintSuccessDialog({super.key, required this.printerName, required this.orderNo});

  final String printerName;
  final String orderNo;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: Container(
        height: 52,
        width: 52,
        decoration: BoxDecoration(
          color: AppColors.mint.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_circle, color: AppColors.mintDark, size: 30),
      ),
      title: const Text(
        'Struk Berhasil Dicetak',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            orderNo,
            style: const TextStyle(
              fontSize: 12,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Dikirim ke $printerName',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppColors.slate),
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Selesai'),
        ),
      ],
    );
  }
}
