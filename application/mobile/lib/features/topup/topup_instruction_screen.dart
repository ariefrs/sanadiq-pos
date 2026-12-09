import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import 'topup_packages_screen.dart';
import 'topup_repository.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

class TopupInstructionScreen extends ConsumerStatefulWidget {
  const TopupInstructionScreen({super.key, required this.invoice});

  final TopupInvoice invoice;

  @override
  ConsumerState<TopupInstructionScreen> createState() => _TopupInstructionScreenState();
}

class _TopupInstructionScreenState extends ConsumerState<TopupInstructionScreen> {
  final _senderController = TextEditingController();
  File? _proof;
  bool _uploading = false;
  String? _error;

  @override
  void dispose() {
    _senderController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null) return;

      // Kompres agar unggahan cepat di jaringan lemah.
      final dir = await getTemporaryDirectory();
      final target = p.join(dir.path, 'bukti_${DateTime.now().millisecondsSinceEpoch}.jpg');
      final compressed = await FlutterImageCompress.compressAndGetFile(
        picked.path,
        target,
        quality: 80,
        minWidth: 1000,
      );

      setState(() {
        _proof = File(compressed?.path ?? picked.path);
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Gagal memilih gambar: $e');
    }
  }

  Future<void> _upload() async {
    final proof = _proof;
    if (proof == null) {
      setState(() => _error = 'Bukti transfer wajib dilampirkan.');
      return;
    }

    setState(() {
      _uploading = true;
      _error = null;
    });

    try {
      final res = await ref.read(topupRepositoryProvider).uploadProof(
            orderId: widget.invoice.orderId,
            file: proof,
            senderName: _senderController.text.trim(),
          );

      if (!mounted) return;
      final telegramSent = res['telegram_sent'] == true;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TopupStatusScreen(
            orderId: widget.invoice.orderId,
            telegramSent: telegramSent,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _copy(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label disalin'), duration: const Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inv = widget.invoice;

    return Scaffold(
      appBar: AppBar(title: const Text('Instruksi Transfer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Status + invoice
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.amber,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'MENUNGGU PEMBAYARAN',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppColors.midnight,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.timer_outlined, size: 14, color: AppColors.slate),
                      const SizedBox(width: 4),
                      Text(
                        '${inv.expiresAt?.difference(DateTime.now()).inHours.clamp(0, 99) ?? 24} jam',
                        style: const TextStyle(fontSize: 11, color: AppColors.slate),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text('Nomor Invoice', style: TextStyle(fontSize: 11, color: AppColors.slate)),
                      const Spacer(),
                      Text(
                        inv.orderId,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.midnight,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.copy, size: 15),
                        onPressed: () => _copy(inv.orderId, 'Nomor invoice'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Total transfer
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.midnight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL HARUS DITRANSFER',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w700,
                    color: AppColors.cloudWhite.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      _currency.format(inv.transferTotal),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.cloudWhite,
                        height: 1.1,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () =>
                          _copy(inv.transferTotal.toStringAsFixed(0), 'Total transfer'),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.mint,
                        foregroundColor: AppColors.onAccent,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: const Size(0, 32),
                      ),
                      child: const Text('Salin', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Nominal pokok (${inv.tokens} token): ${_currency.format(inv.amountPaid)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.cloudWhite.withValues(alpha: 0.75),
                  ),
                ),
                Text(
                  'Kode unik transfer: +${inv.uniqueCode}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.amber,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.amber,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.midnight),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'PENTING: JANGAN DIBULATKAN. Transfer tepat sampai 3 digit terakhir '
                    'agar pembayaran mudah dicocokkan saat verifikasi.',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.midnight,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Rekening / nomor tujuan
          Text(
            inv.isEwallet ? 'Nomor Tujuan' : 'Rekening Tujuan',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.midnight),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Container(
                height: 38,
                width: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.midnight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  inv.paymentMethod,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppColors.cloudWhite,
                  ),
                ),
              ),
              title: Text(
                inv.bankAccountNo,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                inv.bankAccountName,
                style: const TextStyle(fontSize: 11),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.copy, size: 17),
                onPressed: () => _copy(
                  inv.bankAccountNo,
                  inv.isEwallet ? 'Nomor tujuan' : 'Nomor rekening',
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Bukti transfer
          Text(
            inv.isEwallet ? 'Bukti Pembayaran' : 'Bukti Transfer',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.midnight),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_proof != null)
                    Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            _proof!,
                            height: 160,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.check_circle, size: 15, color: AppColors.mintDark),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'File siap diunggah (${(_proof!.lengthSync() / 1024).toStringAsFixed(0)} KB)',
                                style: const TextStyle(fontSize: 11, color: AppColors.mintDark),
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.upload_file, size: 32, color: AppColors.slate),
                          SizedBox(height: 6),
                          Text(
                            'Ketuk untuk pilih tangkapan layar / foto struk ATM',
                            style: TextStyle(fontSize: 11, color: AppColors.slate),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _uploading ? null : () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined, size: 17),
                          label: const Text('Kamera', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _uploading ? null : () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 17),
                          label: const Text('Galeri', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _senderController,
                    decoration: InputDecoration(
                      labelText: inv.isEwallet
                          ? 'Nama pemilik akun pengirim (opsional)'
                          : 'Nama pemilik rekening pengirim (opsional)',
                      hintText: inv.isEwallet
                          ? 'Nama sesuai akun e-wallet pengirim'
                          : 'Nama sesuai rekening pengirim',
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(fontSize: 12, color: AppColors.error),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _uploading ? null : _upload,
            icon: _uploading
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.midnight),
                  )
                : const Icon(Icons.cloud_upload_outlined),
            label: Text(_uploading ? 'Mengunggah…' : 'Kirim Bukti Transfer Sekarang'),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Ubah Metode Pembayaran'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Layar status verifikasi dengan polling otomatis.
class TopupStatusScreen extends ConsumerStatefulWidget {
  const TopupStatusScreen({super.key, required this.orderId, this.telegramSent = true});

  final String orderId;
  final bool telegramSent;

  @override
  ConsumerState<TopupStatusScreen> createState() => _TopupStatusScreenState();
}

class _TopupStatusScreenState extends ConsumerState<TopupStatusScreen> {
  TopupInvoice? _invoice;
  Timer? _poll;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
    // Polling 5 detik sampai status final (sesuai desain).
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_invoice?.isVerified == true || _invoice?.isRejected == true) {
        _poll?.cancel();
        return;
      }
      _refresh();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final inv = await ref.read(topupRepositoryProvider).detail(widget.orderId);
      if (!mounted) return;
      setState(() {
        _invoice = inv;
        _error = null;
      });
      if (inv.isVerified) {
        _poll?.cancel();
        ref.invalidate(billingProvider);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inv = _invoice;

    return Scaffold(
      appBar: AppBar(title: const Text('Status Top-Up')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (inv == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              // Kartu status utama
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.midnight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          inv.isVerified
                              ? Icons.check_circle
                              : inv.isRejected
                                  ? Icons.cancel
                                  : Icons.hourglass_top,
                          color: inv.isVerified
                              ? AppColors.mint
                              : inv.isRejected
                                  ? AppColors.error
                                  : AppColors.amber,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: inv.isVerified
                                ? AppColors.mint
                                : inv.isRejected
                                    ? AppColors.error
                                    : AppColors.amber,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            inv.status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: (inv.isVerified || inv.isRejected) ? Colors.white : AppColors.midnight,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      inv.isVerified
                          ? 'Saldo Token Ditambahkan'
                          : inv.isRejected
                              ? 'Top-Up Ditolak'
                              : inv.isWaiting
                                  ? 'Bukti Pembayaran Terkirim'
                                  : 'Menunggu Pembayaran',
                      style: const TextStyle(
                        color: AppColors.cloudWhite,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      inv.isVerified
                          ? '${inv.tokens} token telah masuk ke saldo Anda.'
                          : inv.isRejected
                              ? (inv.rejectReason ?? 'Hubungi admin untuk informasi lebih lanjut.')
                              : inv.isWaiting
                                  ? 'Estimasi verifikasi 3–10 menit. Saldo bertambah otomatis setelah disetujui.'
                                  : 'Selesaikan transfer lalu unggah bukti pembayaran.',
                      style: TextStyle(
                        color: AppColors.cloudWhite.withValues(alpha: 0.75),
                        fontSize: 11.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Detail transaksi
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _DetailRow(label: 'ID Transaksi', value: inv.orderId),
                      _DetailRow(label: 'Paket', value: '${inv.tokens} Token'),
                      _DetailRow(
                        label: 'Metode',
                        value: '${inv.methodLabel} · kode unik ${inv.uniqueCode}',
                      ),
                      _DetailRow(
                        label: 'Total Transfer',
                        value: _currency.format(inv.transferTotal),
                        emphasize: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Audit trail
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Audit Trail',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                          ),
                          const Spacer(),
                          Text(
                            inv.isVerified ? '4/4' : inv.isWaiting ? '3/4' : '1/4',
                            style: const TextStyle(fontSize: 11, color: AppColors.slate),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _TimelineStep(
                        title: 'Invoice Dibuat',
                        subtitle: 'Status: ${inv.isPending ? 'UNPAID' : 'PAID'}',
                        done: true,
                      ),
                      _TimelineStep(
                        title: 'Bukti Transfer Diunggah',
                        subtitle: inv.proofImage != null ? 'File tersimpan di server' : 'Belum diunggah',
                        done: inv.proofImage != null,
                      ),
                      _TimelineStep(
                        title: 'Notifikasi Telegram',
                        subtitle: widget.telegramSent
                            ? 'Admin alert terkirim'
                            : 'Menunggu konfigurasi bot',
                        done: widget.telegramSent,
                      ),
                      _TimelineStep(
                        title: 'Atomic Credit Update',
                        subtitle: inv.isVerified
                            ? 'Saldo token sudah ditambahkan'
                            : 'Menunggu verifikasi admin',
                        done: inv.isVerified,
                        last: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.sync, size: 15, color: AppColors.cyanDark),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        inv.isVerified || inv.isRejected
                            ? 'Status final. Tidak ada pembaruan lebih lanjut.'
                            : 'Auto-refresh aktif (polling 5 detik). Layar akan diperbarui otomatis.',
                        style: const TextStyle(fontSize: 11, color: AppColors.cyanDark, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(fontSize: 11, color: AppColors.error)),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Kembali ke Dashboard Kasir'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.emphasize = false});

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 11, color: AppColors.slate)),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: emphasize ? 13 : 11.5,
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
                color: emphasize ? AppColors.mintDark : AppColors.midnight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.subtitle,
    required this.done,
    this.last = false,
  });

  final String title;
  final String subtitle;
  final bool done;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 16,
                color: done ? AppColors.mintDark : AppColors.slate.withValues(alpha: 0.5),
              ),
              if (!last)
                Container(
                  width: 2,
                  height: 22,
                  color: done ? AppColors.mintDark : AppColors.border,
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: done ? AppColors.midnight : AppColors.slate,
                  ),
                ),
                Text(subtitle, style: const TextStyle(fontSize: 10.5, color: AppColors.slate)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
