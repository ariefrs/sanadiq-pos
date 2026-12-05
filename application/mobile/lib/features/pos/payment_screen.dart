import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

class PaymentResult {
  const PaymentResult({required this.method, this.cashReceived, this.change});

  final String method;
  final double? cashReceived;
  final double? change;
}

/// Layar pembayaran tap-to-pay: pilih metode, hitung kembalian, konfirmasi.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.total, this.itemCount = 0});

  final double total;
  final int itemCount;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _method = 'Tunai';
  final _cashController = TextEditingController();

  static const _methods = <(String, IconData)>[
    ('Tunai', Icons.payments_outlined),
    ('QRIS', Icons.qr_code_2),
    ('Transfer', Icons.account_balance_outlined),
    ('E-Wallet', Icons.wallet_outlined),
  ];

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  double get _cashReceived => double.tryParse(_cashController.text.replaceAll('.', '')) ?? 0;
  double get _change => _cashReceived - widget.total;
  bool get _canPay => _method != 'Tunai' || _cashReceived >= widget.total;

  void _setCash(double value) {
    _cashController.text = value.toStringAsFixed(0);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final quickAmounts = <double>{
      widget.total,
      (widget.total / 5000).ceil() * 5000,
      (widget.total / 10000).ceil() * 10000,
      (widget.total / 50000).ceil() * 50000,
      (widget.total / 100000).ceil() * 100000,
    }.where((v) => v >= widget.total).toList()
      ..sort();

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Total
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.midnight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL TAGIHAN',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w700,
                    color: AppColors.cloudWhite.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _currency.format(widget.total),
                  style: const TextStyle(
                    color: AppColors.cloudWhite,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                Text(
                  '${widget.itemCount} item',
                  style: TextStyle(
                    color: AppColors.cloudWhite.withValues(alpha: 0.7),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const Text(
            'Metode Pembayaran',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.midnight),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.6,
            children: [
              for (final m in _methods)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _method = m.$1),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _method == m.$1 ? AppColors.mint : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _method == m.$1 ? AppColors.mintDark : AppColors.border,
                        width: _method == m.$1 ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(m.$2, size: 18,
                            color: _method == m.$1 ? Colors.white : AppColors.midnight),
                        const SizedBox(width: 6),
                        Text(
                          m.$1,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _method == m.$1 ? Colors.white : AppColors.midnight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          if (_method == 'Tunai') ...[
            const Text(
              'Uang Diterima',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.midnight),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _cashController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                prefixText: 'Rp ',
                hintText: '0',
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final amount in quickAmounts)
                  ActionChip(
                    label: Text(
                      _currency.format(amount),
                      style: const TextStyle(fontSize: 10.5),
                    ),
                    onPressed: () => _setCash(amount),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _change >= 0
                    ? AppColors.mint.withValues(alpha: 0.12)
                    : AppColors.error.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(
                    _change >= 0 ? 'Kembalian' : 'Kurang',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _change >= 0 ? AppColors.mintDark : AppColors.error,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _currency.format(_change.abs()),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _change >= 0 ? AppColors.mintDark : AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ] else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cyan.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: AppColors.cyanDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tunjukkan kode QRIS / minta transfer sebesar '
                      '${_currency.format(widget.total)}, lalu konfirmasi setelah dana diterima.',
                      style: const TextStyle(fontSize: 11, color: AppColors.cyanDark, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),

          FilledButton.icon(
            onPressed: _canPay
                ? () => Navigator.pop(
                      context,
                      PaymentResult(
                        method: _method,
                        cashReceived: _method == 'Tunai' ? _cashReceived : null,
                        change: _method == 'Tunai' ? _change : null,
                      ),
                    )
                : null,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(
              _canPay ? 'Konfirmasi Pembayaran' : 'Uang diterima kurang',
            ),
          ),
        ],
      ),
    );
  }
}
