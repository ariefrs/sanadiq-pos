import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _dateFormat = DateFormat('d MMM yyyy', 'id_ID');

class ExportSheetOption {
  const ExportSheetOption({
    required this.id,
    required this.title,
    required this.description,
    required this.mandatory,
  });

  final String id;
  final String title;
  final String description;
  final bool mandatory;
}

const _sheetOptions = <ExportSheetOption>[
  ExportSheetOption(
    id: 'summary',
    title: 'Ringkasan Eksekutif & Omzet',
    description: 'Total bruto, diskon, pajak, omzet bersih, rata-rata keranjang',
    mandatory: true,
  ),
  ExportSheetOption(
    id: 'transactions',
    title: 'Rincian Transaksi & Metode Bayar',
    description: 'QRIS, tunai, transfer, e-wallet per transaksi',
    mandatory: true,
  ),
  ExportSheetOption(
    id: 'items',
    title: 'Rekap Penjualan per Item',
    description: 'Qty terjual, omzet, kontribusi per produk',
    mandatory: false,
  ),
  ExportSheetOption(
    id: 'audit',
    title: 'Log Audit & Selisih Kasir',
    description: 'Tutup shift, kas masuk/keluar, selisih laci',
    mandatory: false,
  ),
  ExportSheetOption(
    id: 'stock',
    title: 'Log Mutasi Stok & Waste',
    description: 'Kartu stok bahan baku, rusak/tumpah',
    mandatory: false,
  ),
  ExportSheetOption(
    id: 'tokens',
    title: 'Riwayat Pemakaian Token',
    description: 'Log sinkronisasi cloud & audit timestamp',
    mandatory: false,
  ),
];

class ReportExportScreen extends ConsumerStatefulWidget {
  const ReportExportScreen({super.key});

  @override
  ConsumerState<ReportExportScreen> createState() => _ReportExportScreenState();
}

class _ReportExportScreenState extends ConsumerState<ReportExportScreen> {
  String _format = 'xlsx';
  String _period = 'month';
  DateTime _from = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _to = DateTime.now();
  final Set<String> _sheets = {'summary', 'transactions', 'items', 'audit'};
  String _delivery = 'download';
  bool _notifyWhatsapp = true;
  bool _downloading = false;
  Map<String, dynamic>? _preview;

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.get('/reports/export/preview', query: {
        'from': _from.toUtc().toIso8601String(),
        'to': _to.toUtc().toIso8601String(),
      });
      if (mounted) setState(() => _preview = res);
    } catch (_) {
      // biarkan kosong
    }
  }

  void _applyPeriod(String period) {
    final now = DateTime.now();
    setState(() {
      _period = period;
      switch (period) {
        case 'today':
          _from = DateTime(now.year, now.month, now.day);
          _to = now;
        case '7d':
          _from = now.subtract(const Duration(days: 7));
          _to = now;
        default:
          _from = DateTime(now.year, now.month, 1);
          _to = now;
      }
    });
    _loadPreview();
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (picked == null) return;
    setState(() {
      _period = 'custom';
      _from = picked.start;
      _to = DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59);
    });
    _loadPreview();
  }

  Future<void> _download() async {
    setState(() => _downloading = true);
    try {
      final api = ref.read(apiClientProvider);
      final dir = await getApplicationDocumentsDirectory();
      final stamp = DateFormat('yyyyMMdd-HHmm').format(DateTime.now());
      final fileName = 'laporan-$stamp.$_format';
      final path = p.join(dir.path, fileName);

      await api.raw.download(
        '/reports/export',
        path,
        queryParameters: {
          'format': _format,
          'from': _from.toUtc().toIso8601String(),
          'to': _to.toUtc().toIso8601String(),
          'sheets': _sheets.join(','),
        },
        options: Options(responseType: ResponseType.bytes),
      );

      // Salin juga ke folder Download publik (Android) agar bisa ditemukan
      // pengguna; salinan di direktori privat tetap untuk membuka file.
      String? downloadsPath;
      if (Platform.isAndroid) {
        downloadsPath = await _saveToDownloads(fileName, path);
      }

      if (!mounted) return;
      final result = await OpenFilex.open(path);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            downloadsPath != null
                ? 'Laporan tersimpan di Download: $fileName'
                : (result.type == ResultType.done
                    ? 'Laporan tersimpan: $fileName'
                    : 'Laporan tersimpan di $path'),
          ),
        ),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.fromDio(e).message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengunduh: $e')),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  static const MethodChannel _downloadsChannel =
      MethodChannel('org.pexita.sanadiq.pos/downloads');

  /// Salin berkas laporan ke folder Download publik (Android).
  /// Mengembalikan path/URI bila berhasil, `null` bila gagal (mis. perangkat
  /// lama tanpa izin) sehingga ekspor tetap lanjut memakai salinan privat.
  Future<String?> _saveToDownloads(String fileName, String sourcePath) async {
    try {
      final bytes = await File(sourcePath).readAsBytes();
      // Izin penyimpanan hanya relevan di Android 7–9; Android 10+ memakai
      // MediaStore (tanpa izin). Hasilnya diabaikan agar tidak menggagalkan.
      try {
        await Permission.storage.request();
      } catch (_) {}
      final saved = await _downloadsChannel
          .invokeMethod<String>('saveToDownloads', {
        'fileName': fileName,
        'bytes': bytes,
      });
      return (saved == null || saved.isEmpty) ? null : saved;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderCount = (_preview?['order_count'] as num?)?.toInt() ?? 0;
    final revenue = (_preview?['revenue'] as num?)?.toDouble() ?? 0;
    final shiftCount = (_preview?['shift_count'] as num?)?.toInt() ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Unduh Laporan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Format
          const _SectionLabel('PILIH FORMAT LAPORAN'),
          Row(
            children: [
              Expanded(
                child: _FormatCard(
                  selected: _format == 'xlsx',
                  icon: Icons.grid_on,
                  iconColor: AppColors.mintDark,
                  title: 'Microsoft Excel',
                  subtitle: '.xlsx Spreadsheet',
                  description: 'Data tabular multi-sheet siap audit akuntan',
                  chips: const ['Formula Aktif', 'Multi-Tabs'],
                  onTap: () => setState(() => _format = 'xlsx'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FormatCard(
                  selected: _format == 'pdf',
                  icon: Icons.picture_as_pdf,
                  iconColor: AppColors.error,
                  title: 'Dokumen PDF',
                  subtitle: '.pdf Siap Cetak',
                  description: 'Laporan formal dengan ringkasan & grafik',
                  chips: const ['Siap Cetak', 'Ringkasan'],
                  onTap: () => setState(() => _format = 'pdf'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Periode
          const _SectionLabel('PERIODE LAPORAN'),
          Row(
            children: [
              for (final entry in const [
                ('today', 'Hari Ini'),
                ('7d', '7 Hari'),
                ('month', 'Bulan Ini'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(entry.$2),
                    selected: _period == entry.$1,
                    showCheckmark: false,
                    onSelected: (_) => _applyPeriod(entry.$1),
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _period == entry.$1 ? AppColors.cloudWhite : AppColors.slate,
                    ),
                    selectedColor: AppColors.midnight,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.border),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _pickRange,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.date_range, size: 16, color: AppColors.slate),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_dateFormat.format(_from)} – ${_dateFormat.format(_to)}',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '${_to.difference(_from).inDays + 1} hari kalender · 00:00–23:59 WIB',
                          style: const TextStyle(fontSize: 9.5, color: AppColors.slate),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.edit_outlined, size: 15, color: AppColors.slate),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _Stat(label: 'Transaksi', value: '$orderCount'),
              _Stat(label: 'Omzet', value: _currency.format(revenue)),
              _Stat(label: 'Shift Selesai', value: '$shiftCount'),
            ],
          ),
          const SizedBox(height: 18),

          // Sheet
          Row(
            children: [
              const _SectionLabel('SHEET & DATA DISERTAKAN'),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() {
                  if (_sheets.length == _sheetOptions.length) {
                    _sheets
                      ..clear()
                      ..addAll(_sheetOptions.where((s) => s.mandatory).map((s) => s.id));
                  } else {
                    _sheets.addAll(_sheetOptions.map((s) => s.id));
                  }
                }),
                child: const Text('Pilih Semua', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
          for (final option in _sheetOptions)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: CheckboxListTile(
                value: _sheets.contains(option.id),
                onChanged: option.mandatory
                    ? null
                    : (v) => setState(() {
                          if (v == true) {
                            _sheets.add(option.id);
                          } else {
                            _sheets.remove(option.id);
                          }
                        }),
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.mintDark,
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        option.title,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (option.mandatory) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Wajib',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onAccent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Text(
                  option.description,
                  style: const TextStyle(fontSize: 9.5),
                ),
              ),
            ),
          const SizedBox(height: 14),

          // Tujuan
          const _SectionLabel('TUJUAN & PENGIRIMAN'),
          Card(
            child: Column(
              children: [
                RadioListTile<String>(
                  value: 'download',
                  groupValue: _delivery,
                  onChanged: (v) => setState(() => _delivery = v ?? 'download'),
                  dense: true,
                  activeColor: AppColors.mintDark,
                  title: const Text('Unduh langsung ke perangkat', style: TextStyle(fontSize: 11.5)),
                  subtitle: const Text(
                    'File disimpan di folder dokumen aplikasi',
                    style: TextStyle(fontSize: 9.5),
                  ),
                ),
                const Divider(height: 1),
                RadioListTile<String>(
                  value: 'email',
                  groupValue: _delivery,
                  onChanged: (v) => setState(() => _delivery = v ?? 'email'),
                  dense: true,
                  activeColor: AppColors.mintDark,
                  title: const Text('Kirim salinan ke email owner', style: TextStyle(fontSize: 11.5)),
                  subtitle: const Text(
                    'Belum tersedia — perlu konfigurasi SMTP di server',
                    style: TextStyle(fontSize: 9.5, color: AppColors.amberDark),
                  ),
                ),
                CheckboxListTile(
                  value: _notifyWhatsapp,
                  onChanged: (v) => setState(() => _notifyWhatsapp = v ?? false),
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppColors.mintDark,
                  title: const Text('Kirim notifikasi ringkasan via WhatsApp',
                      style: TextStyle(fontSize: 11.5)),
                  subtitle: const Text(
                    'Belum tersedia — perlu integrasi WhatsApp Business API',
                    style: TextStyle(fontSize: 9.5, color: AppColors.amberDark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.cyan.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 15, color: AppColors.cyanDark),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ekspor laporan standar tidak memotong token. Berkas dibuat '
                    'di server dan langsung diunduh ke perangkat.',
                    style: TextStyle(fontSize: 10.5, color: AppColors.cyanDark, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: _downloading ? null : _download,
            icon: _downloading
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.midnight),
                  )
                : const Icon(Icons.download),
            label: Text(
              _downloading
                  ? 'Menyiapkan berkas…'
                  : 'Unduh Berkas ${_format == 'xlsx' ? 'Excel (.xlsx)' : 'PDF (.pdf)'}',
            ),
          ),
        ],
      ),
    );
  }
}

class _FormatCard extends StatelessWidget {
  const _FormatCard({
    required this.selected,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.chips,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String description;
  final List<String> chips;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.mint.withValues(alpha: 0.10) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.mintDark : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: iconColor),
                const Spacer(),
                if (selected)
                  const Icon(Icons.check_circle, size: 16, color: AppColors.mintDark),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            Text(subtitle, style: const TextStyle(fontSize: 9.5, color: AppColors.slate)),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(fontSize: 9.5, color: AppColors.slate, height: 1.35),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final chip in chips)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      chip,
                      style: const TextStyle(fontSize: 8, color: AppColors.slate),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 9.5, color: AppColors.slate)),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: AppColors.slate,
        ),
      ),
    );
  }
}
