import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import 'topup_instruction_screen.dart';
import 'topup_repository.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

class TopupPackagesScreen extends ConsumerStatefulWidget {
  const TopupPackagesScreen({super.key});

  @override
  ConsumerState<TopupPackagesScreen> createState() => _TopupPackagesScreenState();
}

class _TopupPackagesScreenState extends ConsumerState<TopupPackagesScreen> {
  String? _selectedCode;
  /// Kode bank aktif. Daftar bank berasal dari server; nilai ini hanya
  /// preferensi awal dan akan diganti bank pertama bila tidak tersedia.
  String _paymentMethod = 'MANDIRI';
  bool _creating = false;

  /// Batas & langkah slider nominal top-up.
  static const double _minAmount = 5000;
  static const double _maxAmount = 50000000;
  static const double _step = 5000;

  /// Nominal terpilih pada slider (kelipatan 5.000).
  double _sliderAmount = 50000;

  /// True bila pengguna memakai slider, bukan paket.
  bool _useCustom = false;

  /// Jumlah token hasil konversi memakai tarif BASE_TOKEN_PER_ORDER dari server.
  int _tokensFor(num amount, TopupCatalog catalog) => catalog.tokensFor(amount);

  /// Kode bank yang benar-benar tersedia di server; fallback ke bank pertama.
  String _effectiveMethod(TopupCatalog catalog) {
    if (catalog.banks.any((b) => b.code == _paymentMethod)) return _paymentMethod;
    return catalog.banks.isNotEmpty ? catalog.banks.first.code : _paymentMethod;
  }

  /// Label ringkas untuk tombol preset: 50rb, 100rb, 500rb, 1jt.
  static String _shortAmount(int amount) {
    if (amount >= 1000000) {
      final juta = amount / 1000000;
      return '${juta == juta.roundToDouble() ? juta.round() : juta.toStringAsFixed(1)}jt';
    }
    return '${(amount / 1000).round()}rb';
  }

  Future<void> _createInvoice() async {
    final custom = _useCustom ? _sliderAmount.round() : null;
    if (_selectedCode == null && custom == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih paket atau geser nominal top-up.')),
      );
      return;
    }

    setState(() => _creating = true);
    try {
      final invoice = await ref.read(topupRepositoryProvider).request(
            packageCode: _selectedCode,
            amountPaid: _selectedCode == null ? custom : null,
            paymentMethod: _effectiveMethod(ref.read(topupCatalogProvider).valueOrNull ?? const TopupCatalog(packages: [], banks: [], ttlHours: 24, tokenRate: 500)),
          );

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TopupInstructionScreen(invoice: invoice),
        ),
      );
      ref.invalidate(topupHistoryProvider);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(topupCatalogProvider);
    final billing = ref.watch(billingProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Top Up Token')),
      body: catalog.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$e', textAlign: TextAlign.center),
          ),
        ),
        data: (data) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Saldo saat ini
              billing.maybeWhen(
                data: (b) => Container(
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
                          const Icon(Icons.bolt, color: AppColors.cloudWhite, size: 18),
                          const SizedBox(width: 6),
                          const Text(
                            'Dompet Kuota Kasir',
                            style: TextStyle(color: AppColors.cloudWhite, fontSize: 13),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.mint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'AKTIF',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${b['token_balance'] ?? 0} Token',
                        style: const TextStyle(
                          color: AppColors.cloudWhite,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Estimasi aman untuk ~${b['token_balance'] ?? 0} transaksi kasir.',
                        style: TextStyle(
                          color: AppColors.cloudWhite.withValues(alpha: 0.7),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                orElse: () => const SizedBox.shrink(),
              ),
              const SizedBox(height: 20),
              const Text(
                'Pilih Paket Token',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.midnight),
              ),
              const SizedBox(height: 2),
              const Text(
                'Aktivasi instan dan saldo langsung bertambah setelah verifikasi top up.',
                style: TextStyle(fontSize: 11.5, color: AppColors.slate),
              ),
              const SizedBox(height: 12),
              for (final pkg in data.packages)
                _PackageCard(
                  package: pkg,
                  selected: _selectedCode == pkg.code,
                  onTap: () => setState(() {
                    _selectedCode = pkg.code;
                    _useCustom = false;
                  }),
                ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Atau Geser Nominal Top-Up',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Kelipatan ${_currency.format(_step)} · '
                        '${_currency.format(_minAmount)} – ${_currency.format(_maxAmount)}',
                        style: const TextStyle(fontSize: 11, color: AppColors.slate),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            _currency.format(_sliderAmount),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.midnight,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.mint.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${_tokensFor(_sliderAmount, data)} Token',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.mintDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _sliderAmount,
                        min: _minAmount,
                        max: _maxAmount,
                        divisions: ((_maxAmount - _minAmount) / _step).round(),
                        activeColor: AppColors.mintDark,
                        label: _currency.format(_sliderAmount),
                        onChanged: (value) => setState(() {
                          // Kunci ke kelipatan 5.000.
                          _sliderAmount = (value / _step).round() * _step;
                          _selectedCode = null;
                          _useCustom = true;
                        }),
                      ),
                      Row(
                        children: [
                          Text(
                            _currency.format(_minAmount),
                            style: const TextStyle(fontSize: 9.5, color: AppColors.slate),
                          ),
                          const Spacer(),
                          Text(
                            _currency.format(_maxAmount),
                            style: const TextStyle(fontSize: 9.5, color: AppColors.slate),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Preset cepat agar nominal umum tidak perlu digeser presisi.
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final preset in const [50000, 100000, 500000, 1000000])
                            ChoiceChip(
                              label: Text(
                                _shortAmount(preset),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _useCustom && _sliderAmount == preset
                                      ? AppColors.cloudWhite
                                      : AppColors.slate,
                                ),
                              ),
                              selected: _useCustom && _sliderAmount == preset,
                              showCheckmark: false,
                              onSelected: (_) => setState(() {
                                _sliderAmount = preset.toDouble();
                                _selectedCode = null;
                                _useCustom = true;
                              }),
                              selectedColor: AppColors.midnight,
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: AppColors.border),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tarif ${_currency.format(data.tokenRate)} / token',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.slate),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Metode Pembayaran Transfer',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.midnight),
              ),
              const SizedBox(height: 8),
              for (final bank in data.banks)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: RadioListTile<String>(
                    value: bank.code,
                    groupValue: _effectiveMethod(data),
                    onChanged: (v) => setState(() => _paymentMethod = v ?? _paymentMethod),
                    dense: true,
                    activeColor: AppColors.mintDark,
                    title: Text(
                      'Bank ${bank.code}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bank.accountNo,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.midnight,
                          ),
                        ),
                        Text(
                          'a.n. ${bank.accountName}',
                          style: const TextStyle(fontSize: 10.5, color: AppColors.slate),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 16, color: AppColors.cyanDark),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Invoice akan menambahkan kode unik 3 digit pada nominal transfer. '
                        'Setelah bukti diunggah, notifikasi dikirim ke Tim Admin '
                        'untuk verifikasi cepat.',
                        style: TextStyle(fontSize: 11.5, color: AppColors.cyanDark, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _creating ? null : _createInvoice,
                icon: _creating
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.midnight),
                      )
                    : const Icon(Icons.receipt_long),
                label: Text(_creating ? 'Membuat invoice…' : 'Lanjut & Buat Invoice'),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const TopupHistoryScreen()),
                  ),
                  child: const Text('Lihat riwayat top-up'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({required this.package, required this.selected, required this.onTap});

  final TopupPackage package;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.mintDark : AppColors.border,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: selected ? AppColors.mint : AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  package.isPopular ? Icons.thumb_up_alt_outlined : Icons.storefront_outlined,
                  size: 20,
                  color: selected ? Colors.white : AppColors.midnight,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            package.name,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (package.badge != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: package.isPopular ? AppColors.mint : AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              package.badge!,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: package.isPopular ? Colors.white : AppColors.midnight,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${package.tokens} Token · ${_currency.format(package.pricePerToken)}/token',
                      style: const TextStyle(fontSize: 11, color: AppColors.slate),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _currency.format(package.price),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.midnight,
                    ),
                  ),
                  if (package.priceBefore != null)
                    Text(
                      _currency.format(package.priceBefore),
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.slate,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TopupHistoryScreen extends ConsumerWidget {
  const TopupHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(topupHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Top-Up')),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(child: Text('$e')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('Belum ada riwayat top-up.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final inv = list[index];
              return Card(
                child: ListTile(
                  dense: true,
                  title: Text(
                    inv.orderId,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${inv.tokens} token · ${_currency.format(inv.transferTotal)}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: _StatusChip(status: inv.status),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TopupStatusScreen(orderId: inv.orderId),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'verified' => ('Terverifikasi', AppColors.mint),
      'waiting_verification' => ('Menunggu Verifikasi', AppColors.amber),
      'rejected' => ('Ditolak', AppColors.error),
      'expired' => ('Kedaluwarsa', AppColors.slate),
      _ => ('Menunggu Bayar', AppColors.amber),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color == AppColors.error ? Colors.white : AppColors.midnight,
        ),
      ),
    );
  }
}
