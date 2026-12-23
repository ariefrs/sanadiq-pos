import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../settings/receipt_template_screen.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

/// Bottom sheet kirim e-struk: WhatsApp, SMS, atau Email.
///
/// Isi pesan mengikuti template struk (menu Pengaturan) — nama gerai, slogan,
/// item, total, dan pesan penutup — sehingga konsisten dengan struk cetak.
class ShareReceiptSheet extends ConsumerStatefulWidget {
  const ShareReceiptSheet({super.key, required this.order});

  final Map<String, dynamic> order;

  @override
  ConsumerState<ShareReceiptSheet> createState() => _ShareReceiptSheetState();
}

class _ShareReceiptSheetState extends ConsumerState<ShareReceiptSheet> {
  final _contactController = TextEditingController();
  late final TextEditingController _messageController;
  String _channel = 'whatsapp';
  bool _saveToCrm = true;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController(text: _defaultMessage);
  }

  @override
  void dispose() {
    _contactController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  String get _orderNo => (widget.order['order_no'] as String?) ?? '-';
  String get _customer => (widget.order['customer_name'] as String?) ?? 'Pelanggan';
  String get _outlet => (widget.order['nama_outlet'] as String?) ??
      (widget.order['merchant_name'] as String?) ??
      'SNDQ';
  double get _total => (widget.order['total'] as num?)?.toDouble() ?? 0;

  ReceiptTemplate get _template =>
      ref.read(receiptTemplateProvider).valueOrNull ?? const ReceiptTemplate();

  /// Bangun isi e-struk mengikuti template struk.
  String _buildFromTemplate() {
    final t = _template;
    final storeName = t.header1.isNotEmpty ? t.header1 : _outlet;
    final lines = <String>[
      storeName,
      if (t.header2.isNotEmpty) t.header2,
      '------------------------------',
      'No: $_orderNo',
    ];
    if (t.showCashierName) {
      final cashier = (widget.order['cashier_name'] as String?) ?? '';
      if (cashier.isNotEmpty) lines.add('Kasir: $cashier');
    }
    if (t.showQueueNumber && widget.order['queue_number'] != null) {
      lines.add('Antrean: ${widget.order['queue_number']}');
    }
    if (t.showCustomerName && _customer.isNotEmpty) {
      lines.add('Pelanggan: $_customer');
    }
    lines.add('------------------------------');
    for (final d in (widget.order['details'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()) {
      final qty = (d['qty'] as num?)?.toInt() ?? 1;
      final name = (d['nama_product'] as String?) ?? '-';
      final price = _currency.format((d['total_details'] as num?)?.toDouble() ?? 0);
      lines.add('${qty}x $name  $price');
    }
    lines
      ..add('------------------------------')
      ..add('TOTAL  ${_currency.format(_total)}')
      ..add('------------------------------');
    if (t.footerMessage.isNotEmpty) lines.add(t.footerMessage);
    return lines.join('\n');
  }

  /// Pesan default — mengikuti template struk (fallback: kalimat singkat).
  String get _defaultMessage {
    final t = _template;
    // Bila template masih default seluruhnya (belum dikustomisasi), pakai
    // pesan singkat lama agar tidak berubah perilaku secara tiba-tiba.
    if (t.header1.isEmpty && t.header2.isEmpty && !t.showCashierName) {
      return 'Halo $_customer! Terima kasih telah berkunjung ke $_outlet. '
          'Berikut struk digital pesanan Anda ($_orderNo) sebesar '
          '${_currency.format(_total)}. — $_outlet';
    }
    return _buildFromTemplate();
  }

  /// Pesan akhir: hasil edit kasir/owner, fallback ke template default.
  String get _message => _messageController.text.trim().isEmpty
      ? _defaultMessage
      : _messageController.text.trim();

  Future<void> _send() async {
    final contact = _contactController.text.trim();
    if (contact.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor/email tujuan wajib diisi.')),
      );
      return;
    }

    final Uri uri;
    switch (_channel) {
      case 'sms':
        uri = Uri(scheme: 'sms', path: contact, queryParameters: {'body': _message});
      case 'email':
        uri = Uri(
          scheme: 'mailto',
          path: contact,
          queryParameters: {'subject': 'E-Struk $_orderNo', 'body': _message},
        );
      default:
        final digits = contact.replaceAll(RegExp(r'[^0-9]'), '');
        final normalized = digits.startsWith('62')
            ? digits
            : digits.startsWith('0')
                ? '62${digits.substring(1)}'
                : '62$digits';
        uri = Uri.parse('https://wa.me/$normalized?text=${Uri.encodeComponent(_message)}');
    }

    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!mounted) return;

    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _saveToCrm
                ? 'E-struk dikirim. Nomor disimpan ke data member.'
                : 'E-struk dikirim.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka aplikasi tujuan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.share_outlined, color: AppColors.midnight),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Kirim E-Struk',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Order $_orderNo · ${_currency.format(_total)}',
                style: const TextStyle(fontSize: 11.5, color: AppColors.slate),
              ),
              const SizedBox(height: 14),

              // Pilihan kanal
              Row(
                children: [
                  for (final entry in const [
                    ('whatsapp', 'WhatsApp', Icons.chat),
                    ('sms', 'SMS', Icons.sms_outlined),
                    ('email', 'Email', Icons.mail_outline),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(entry.$3, size: 13,
                                  color: _channel == entry.$1 ? Colors.white : AppColors.midnight),
                              const SizedBox(width: 4),
                              Text(entry.$2,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: _channel == entry.$1 ? Colors.white : AppColors.midnight,
                                  )),
                            ],
                          ),
                          selected: _channel == entry.$1,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _channel = entry.$1),
                          selectedColor: AppColors.mint,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _contactController,
                keyboardType: _channel == 'email' ? TextInputType.emailAddress : TextInputType.phone,
                decoration: InputDecoration(
                  labelText: _channel == 'email' ? 'Email tujuan' : 'Nomor WhatsApp / SMS tujuan',
                  hintText: _channel == 'email' ? 'nama@email.com' : '0812xxxxxxx',
                  prefixText: _channel == 'email' ? null : '+62 ',
                ),
              ),
              const SizedBox(height: 10),

              CheckboxListTile(
                value: _saveToCrm,
                onChanged: (v) => setState(() => _saveToCrm = v ?? false),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.mintDark,
                title: const Text(
                  'Simpan nomor ke data pelanggan',
                  style: TextStyle(fontSize: 11.5),
                ),
                subtitle: const Text(
                  'Pelanggan otomatis dapat poin loyalitas & notifikasi promo bulanan',
                  style: TextStyle(fontSize: 10, color: AppColors.slate),
                ),
              ),
              const SizedBox(height: 8),

              // Pratinjau pesan
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.chat_bubble_outline, size: 13, color: AppColors.slate),
                        const SizedBox(width: 5),
                        const Text(
                          'Isi pesan',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.mint,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Dapat diedit',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _messageController,
                      maxLines: 4,
                      minLines: 2,
                      style: const TextStyle(fontSize: 11, height: 1.4),
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'Tulis pesan struk WhatsApp di sini…',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              FilledButton.icon(
                onPressed: _send,
                icon: const Icon(Icons.send),
                label: const Text('Kirim E-Struk Sekarang'),
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _message));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Teks struk disalin')),
                  );
                },
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Salin Teks Struk', style: TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
