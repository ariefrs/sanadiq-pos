import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../core/config/app_config.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import 'print_preview_screen.dart';
import 'share_receipt_sheet.dart';
import '../settings/receipt_template_screen.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _dateFormat = DateFormat('d MMM yyyy, HH:mm', 'id_ID');

/// Profil merchant (NPWP & alamat) untuk header/footer struk on-screen.
final _merchantProfileProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  try {
    return await ref.watch(apiClientProvider).get('/merchants/me');
  } catch (_) {
    return const <String, dynamic>{};
  }
});

final orderDetailProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>(
  (ref, orderId) async {
    final api = ref.watch(apiClientProvider);
    return api.get('/orders/$orderId');
  },
);

class ReceiptDetailScreen extends ConsumerWidget {
  const ReceiptDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(orderDetailProvider(orderId));
    final tpl = ref.watch(receiptTemplateProvider).valueOrNull ?? const ReceiptTemplate();
    final merchant = ref.watch(_merchantProfileProvider).valueOrNull ?? const <String, dynamic>{};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(orderDetailProvider(orderId)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$e', textAlign: TextAlign.center),
          ),
        ),
        data: (data) {
          final status = (data['status'] as num?)?.toInt() ?? 0;
          final isVoid = status == 9;
          final details = (data['details'] as List<dynamic>? ?? const [])
              .cast<Map<String, dynamic>>()
              .where((d) => (d['is_void'] as num?)?.toInt() != 1)
              .toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header status
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (data['order_no'] as String?) ?? '-',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.midnight,
                          ),
                        ),
                        Text(
                          data['tgl_order'] == null
                              ? '-'
                              : _dateFormat.format(
                                  DateTime.parse(data['tgl_order'].toString()).toLocal(),
                                ),
                          style: const TextStyle(fontSize: 11, color: AppColors.slate),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: isVoid ? AppColors.error : AppColors.mint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isVoid ? 'VOID / BATAL' : 'LUNAS',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Kartu struk
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    // Header toko dari template struk (fallback nama outlet).
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          if (tpl.printLogo) ...[
                            if ((merchant['logo'] as String?)?.isNotEmpty ?? false)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  _absUrl(merchant['logo'] as String),
                                  height: 52,
                                  width: 52,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.storefront,
                                      size: 22,
                                      color: AppColors.midnight),
                                ),
                              )
                            else
                              const Icon(Icons.storefront, size: 22, color: AppColors.midnight),
                            const SizedBox(height: 6),
                          ],
                          Text(
                            tpl.header1.isNotEmpty
                                ? tpl.header1
                                : ((data['nama_outlet'] as String?) ?? 'SNDQ'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.midnight,
                            ),
                          ),
                          if (tpl.header2.isNotEmpty)
                            Text(
                              tpl.header2,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10, color: AppColors.slate),
                            ),
                          if (_resolveAddress(tpl, merchant).isNotEmpty)
                            Text(
                              _resolveAddress(tpl, merchant),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10, color: AppColors.slate),
                            ),
                          if (tpl.showNpwp && ((merchant['npwp'] as String?) ?? '').isNotEmpty)
                            Text(
                              'NPWP: ${merchant['npwp']}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10, color: AppColors.slate),
                            ),
                          Text(
                            'Kasir: ${(data['cashier_name'] as String?) ?? '-'}',
                            style: const TextStyle(fontSize: 10.5, color: AppColors.slate),
                          ),
                          if (data['customer_name'] != null)
                            Text(
                              'Pelanggan: ${data['customer_name']}',
                              style: const TextStyle(fontSize: 10.5, color: AppColors.slate),
                            ),
                        ],
                      ),
                    ),
                    const _DashedDivider(),
                    // Item
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RINCIAN ITEM (${details.length})',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: AppColors.slate,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final item in details)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 26,
                                    child: Text(
                                      '${item['qty']}x',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.slate,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          (item['nama_product'] as String?) ?? '-',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        if ((item['keterangan'] as String?)?.isNotEmpty ?? false)
                                          Text(
                                            item['keterangan'] as String,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontStyle: FontStyle.italic,
                                              color: AppColors.slate,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    _currency.format(
                                      (item['total_details'] as num?)?.toDouble() ?? 0,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const _DashedDivider(),
                    // Total
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _TotalLine(
                            label: 'Subtotal',
                            value: _currency.format(
                              (data['sub_total'] as num?)?.toDouble() ?? 0,
                            ),
                          ),
                          if (((data['discount'] as num?)?.toDouble() ?? 0) > 0)
                            _TotalLine(
                              label: 'Diskon',
                              value:
                                  '- ${_currency.format((data['discount'] as num?)?.toDouble() ?? 0)}',
                            ),
                          if (((data['vat'] as num?)?.toDouble() ?? 0) > 0)
                            _TotalLine(
                              label: 'Pajak',
                              value: _currency.format((data['vat'] as num?)?.toDouble() ?? 0),
                            ),
                          const Divider(height: 18),
                          Row(
                            children: [
                              const Text(
                                'TOTAL',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.midnight,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                _currency.format((data['total'] as num?)?.toDouble() ?? 0),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.mintDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Pembayaran: ${(data['pembayaran_via'] as String?) ?? '-'}',
                            style: const TextStyle(fontSize: 10.5, color: AppColors.slate),
                          ),
                        ],
                      ),
                    ),
                    const _DashedDivider(),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text(
                            (data['client_uuid'] as String?) ?? '-',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontFamily: 'monospace',
                              color: AppColors.slate.withValues(alpha: 0.7),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tpl.footerMessage.isNotEmpty
                                ? tpl.footerMessage
                                : 'Terima kasih atas kunjungan Anda!',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 10, color: AppColors.slate),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Aksi
              const Text(
                'AKSI CETAK & BERBAGI',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: AppColors.slate,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PrintPreviewScreen(
                      orderNo: (data['order_no'] as String?) ?? '-',
                      items: (data['details'] as List<dynamic>? ?? const [])
                          .cast<Map<String, dynamic>>(),
                      total: (data['total'] as num?)?.toDouble() ?? 0,
                      queueNumber: data['queue_number']?.toString(),
                      outletName: (data['nama_outlet'] as String?) ?? 'SNDQ',
                    ),
                  ),
                ),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Cetak Struk Thermal'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        backgroundColor: AppColors.cloudWhite,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (_) => ShareReceiptSheet(order: data),
                      ),
                      icon: const Icon(Icons.share_outlined, size: 17),
                      label: const Text('Kirim E-Struk', style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: data['order_no'] as String? ?? ''));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Nomor order disalin')),
                        );
                      },
                      icon: const Icon(Icons.copy_outlined, size: 17),
                      label: const Text('Salin No.', style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                ],
              ),
              if (!isVoid) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _voidOrder(context, ref, data),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                  ),
                  icon: const Icon(Icons.cancel_outlined, size: 17),
                  label: const Text('Ajukan Void / Refund', style: TextStyle(fontSize: 11.5)),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  String _receiptText(Map<String, dynamic> data) {
    final buffer = StringBuffer()
      ..writeln((data['nama_outlet'] as String?) ?? 'SNDQ')
      ..writeln('Kasir: ${(data['cashier_name'] as String?) ?? '-'}')
      ..writeln('No: ${(data['order_no'] as String?) ?? '-'}')
      ..writeln('--------------------------------');
    for (final d in (data['details'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>()) {
      buffer.writeln(
        '${d['qty']}x ${d['nama_product']}  ${_currency.format((d['total_details'] as num?)?.toDouble() ?? 0)}',
      );
    }
    buffer
      ..writeln('--------------------------------')
      ..writeln('TOTAL  ${_currency.format((data['total'] as num?)?.toDouble() ?? 0)}')
      ..writeln('${(data['pembayaran_via'] as String?) ?? ''}')
      ..writeln('Terima kasih!');
    return buffer.toString();
  }

  List<int> _escPos(String text) {
    final bytes = <int>[0x1B, 0x61, 0x01];
    bytes.addAll(text.codeUnits);
    bytes.addAll([0x0A, 0x0A, 0x0A, 0x1D, 0x56, 0x00]);
    return bytes;
  }

  Future<void> _voidOrder(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> data,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajukan Void?'),
        content: const Text(
          'Transaksi akan ditandai batal. Tindakan ini tercatat di audit log.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Void'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(apiClientProvider).post('/orders/${data['order_id']}/void');
      ref.invalidate(orderDetailProvider(data['order_id'] as int));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi dibatalkan.')),
      );
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const dashWidth = 4.0;
          const dashSpace = 3.0;
          final count = (constraints.maxWidth / (dashWidth + dashSpace)).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              count,
              (_) => Container(width: dashWidth, height: 1, color: AppColors.border),
            ),
          );
        },
      ),
    );
  }
}

class _TotalLine extends StatelessWidget {
  const _TotalLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.slate)),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Alamat gerai untuk header struk: dari template bila diisi, fallback ke
/// profil merchant (alamat + kota + telepon).
String _resolveAddress(ReceiptTemplate tpl, Map<String, dynamic> merchant) {
  if (tpl.address.isNotEmpty) return tpl.address;
  final parts = [
    (merchant['address'] as String?) ?? '',
    if ((merchant['city'] as String?)?.isNotEmpty ?? false)
      (merchant['city'] as String?)!,
    if ((merchant['phone'] as String?)?.isNotEmpty ?? false)
      'Telp ${merchant['phone']}',
  ].where((p) => p.isNotEmpty).toList();
  return parts.join(', ');
}

/// Bangun URL absolut dari path relatif (mis. `/uploads/logo/x.jpg`).
String _absUrl(String path) {
  if (path.startsWith('http')) return path;
  final base = Uri.parse(AppConfig.apiBaseUrl);
  return '${base.origin}$path';
}
