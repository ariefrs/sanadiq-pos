import 'dart:html' as html;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/admin_models.dart';
import '../../core/providers.dart';
import '../../core/widgets/admin_table.dart';
import '../../core/widgets/filter_chips.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_pill.dart';

/// Daftar invoice top-up & log webhook verifikasi.
class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key});

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  String _filter = 'All';

  static const _options = ['All', 'Verified', 'Pending', 'Expired'];

  /// Nilai `status` yang dikirim ke `/admin/invoices`.
  ///
  /// 'Pending' = belum dibayar + bukti sudah dilampirkan (menunggu verifikasi),
  /// karena keduanya adalah antrean kerja admin.
  static String _statusOf(String label) => switch (label) {
        'Verified' => 'verified',
        'Pending' => 'pending',
        'Expired' => 'expired',
        _ => 'all',
      };

  /// Status yang boleh diverifikasi manual (bukti sudah dilampirkan).
  static bool _canVerify(String status) => status == 'waiting_verification' || status == 'pending';

  @override
  Widget build(BuildContext context) {
    final invoicesAsync = ref.watch(invoicesProvider(_statusOf(_filter)));

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Top-Up Invoices & Webhook Logs',
          description: 'Verifikasi pembayaran top-up token & inspeksi payload webhook.',
        ),
        const SizedBox(height: 20),
        FilterChipRow(options: _options, selected: _filter, onSelected: (v) => setState(() => _filter = v)),
        const SizedBox(height: 16),
        invoicesAsync.when(
          data: (invoices) => AdminTable(
            columns: const [
              DataColumn(label: Text('Invoice Number')),
              DataColumn(label: Text('Merchant')),
              DataColumn(label: Text('Tokens')),
              DataColumn(label: Text('Amount (IDR)')),
              DataColumn(label: Text('Webhook Status')),
              DataColumn(label: Text('Paid At')),
              DataColumn(label: Text('Actions')),
            ],
            rows: [
              for (final i in invoices)
                DataRow(
                  cells: [
                    DataCell(Text(i.orderId, style: const TextStyle(fontSize: 12, fontFamily: 'Inter'))),
                    DataCell(Text(i.merchantName)),
                    DataCell(Text('${i.tokensRewarded}')),
                    DataCell(Text('Rp ${_rp(i.amountPaid)}')),
                    DataCell(_webhookPill(i.paymentStatus)),
                    DataCell(Text(i.paidAt ?? '—', style: const TextStyle(fontSize: 12))),
                    DataCell(Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.code, size: 16),
                          label: const Text('Inspect'),
                          onPressed: () => _inspect(i),
                        ),
                        if (i.proofImage != null)
                          TextButton.icon(
                            icon: const Icon(Icons.image_outlined, size: 16),
                            label: const Text('View Proof'),
                            onPressed: () => _viewProof(context, i),
                          ),
                        if (_canVerify(i.paymentStatus))
                          TextButton.icon(
                            icon: const Icon(Icons.verified_outlined, size: 16),
                            label: const Text('Verify'),
                            onPressed: () => _verify(i),
                          ),
                      ],
                    )),
                  ],
                ),
            ],
          ),
          loading: () => const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator())),
          error: (e, _) => _ErrorBox(message: '$e'),
        ),
      ],
    );
  }

  Widget _webhookPill(String status) {
    final tone = switch (status) {
      'verified' => 'success',
      'pending' => 'neutral',
      'waiting_verification' => 'warning',
      'expired' || 'rejected' => 'error',
      _ => 'neutral',
    };
    final label = switch (status) {
      'waiting_verification' => 'Waiting Verification',
      'rejected' => 'Rejected',
      _ => status.replaceFirst(status[0], status[0].toUpperCase()),
    };
    return StatusPill(label: label, tone: tone);
  }

  /// Buka bukti transfer di tab baru. `proofImage` bersifat relatif terhadap
  /// origin (admin & API berada di host yang sama), mis. `/uploads/topup/x.jpg`.
  void _viewProof(BuildContext context, TopupInvoice i) {
    final url = Uri.base.origin + (i.proofImage ?? '');
    html.window.open(url, '_blank');
  }

  Future<void> _inspect(TopupInvoice i) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Detail Invoice'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row('Order ID', i.orderId),
            _row('Merchant', '${i.merchantName} (${i.merchantCode})'),
            _row('Token', '${i.tokensRewarded}'),
            _row('Nominal', 'Rp ${_rp(i.amountPaid)}'),
            _row('Total transfer', 'Rp ${_rp(i.transferTotal)}'),
            _row('Metode', i.paymentMethod == null ? '—' : i.methodLabel),
            if (i.accountNo != null)
              _row('Tujuan', '${i.accountNo}${i.accountName == null ? '' : ' a.n. ${i.accountName}'}'),
            _row('Pengirim', i.senderName ?? '—'),
            _row('Bukti transfer', i.proofImage == null ? 'Belum ada' : 'Tersedia'),
            _row('Status', i.paymentStatus),
            _row('Dibuat', i.createdAt),
            _row('Dibayar', i.paidAt ?? '—'),
            _row('Diverifikasi', i.verifiedAt ?? '—'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Tutup')),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 110, child: Text(k, style: const TextStyle(color: Colors.grey, fontSize: 12))),
            Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
          ],
        ),
      );

  Future<void> _verify(TopupInvoice i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verifikasi manual?'),
        content: Text('Verifikasi "${i.orderId}" dan kreditkan ${i.tokensRewarded} token ke ${i.merchantName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Verifikasi')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).verifyInvoice(i.id);
      ref.invalidate(invoicesProvider);
      if (mounted) _showSnack('Invoice ${i.orderId} terverifikasi.');
    } catch (e) {
      if (mounted) _showSnack('Gagal verifikasi: $e');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  static String _rp(String decimal) {
    final v = double.tryParse(decimal) ?? 0;
    final s = v.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 32),
            const SizedBox(height: 8),
            Text('Gagal memuat data', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}