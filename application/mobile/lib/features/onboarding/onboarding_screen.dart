import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_logo.dart';
import 'public_catalog.dart';

/// Onboarding 2 langkah: ekosistem fitur & model kredit token.
/// Ditampilkan sekali sebelum layar login (flag disimpan di SQLite lokal).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, required this.onFinish});

  final VoidCallback onFinish;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(databaseProvider).setMeta('onboarding_done', '1');
    widget.onFinish();
  }

  void _next() {
    if (_page == 0) {
      _controller.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cloudWhite,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  BrandLogo.mark(size: 26),
                  const SizedBox(width: 8),
                  const Text(
                    'Sanadiq POS',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.midnight,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    child: const Text('Lewati', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            // Progress
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        height: 6,
                        width: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.mintDark,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'LANGKAH ${_page + 1} DARI 2',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: AppColors.mintDark,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _page == 0 ? 'Berikutnya: Model Token' : 'Selesai',
                        style: const TextStyle(fontSize: 10, color: AppColors.slate),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (_page + 1) / 2,
                      minHeight: 5,
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.mintDark),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: const [_EcosystemPage(), _TokenModelPage()],
              ),
            ),
            // CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _next,
                      child: Text(
                        _page == 0
                            ? 'Lanjut: Pelajari Sistem Kredit Token'
                            : 'Mulai Gunakan Sanadiq POS',
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: _finish,
                    child: const Text(
                      'Lewati tur (langsung ke kasir)',
                      style: TextStyle(fontSize: 11.5, color: AppColors.slate),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- langkah 1

class _EcosystemPage extends StatelessWidget {
  const _EcosystemPage();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.mint.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt, size: 13, color: AppColors.mintDark),
              SizedBox(width: 4),
              Text(
                'Solusi Lengkap Kasir UMKM Modern',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.mintDark,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Operasional Kasir Kilat,\nBebas Ribet & Offline-First',
          style: TextStyle(
            fontSize: 24,
            height: 1.2,
            fontWeight: FontWeight.w800,
            color: AppColors.midnight,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Kelola pesanan, multi-channel receipt, dan sinkronisasi otomatis '
          'dari kasir ke cloud tanpa hambatan.',
          style: TextStyle(fontSize: 12, color: AppColors.slate, height: 1.45),
        ),
        const SizedBox(height: 16),
        const _FeatureCard(
          icon: Icons.touch_app_outlined,
          title: 'Kasir Tap-to-Order',
          badge: 'Instant POS',
          body: 'Input menu, varian rasa, dine-in/takeaway, dan pantau antrean '
              'pesanan real-time tanpa latensi.',
          chips: ['Es Kopi Susu Aren', 'Toast Coklat Keju', '+ Meja 04'],
        ),
        const _FeatureCard(
          icon: Icons.qr_code_2,
          title: 'Pembayaran Fleksibel',
          badge: 'Auto-Verify',
          body: 'Integrasi QRIS dinamis otomatis terverifikasi, tunai, EDC, '
              'hingga split bill cerdas.',
          statusLabel: 'QRIS Terverifikasi',
          statusValue: 'Rp 48.000',
        ),
        const _FeatureCard(
          icon: Icons.receipt_long_outlined,
          title: 'Multi-Channel E-Struk',
          badge: 'ESC/POS',
          body: 'Cetak struk via printer Bluetooth & LAN ESC/POS atau kirim '
              'e-struk instan ke WhatsApp & SMS pelanggan.',
          chips: ['Thermal 58/80mm', 'Kirim WhatsApp'],
        ),
        const _FeatureCard(
          icon: Icons.point_of_sale_outlined,
          title: 'Shift Kasir & Laci Uang',
          badge: 'X/Z Report',
          body: 'Pantau modal awal, cash in/out, selisih laci kas, serta cetak '
              'laporan rekonsiliasi harian dengan akurat.',
          statusLabel: 'Status Shift Pagi',
          statusValue: 'Seimbang (0 Selisih)',
        ),
        const _FeatureCard(
          icon: Icons.sync,
          title: 'Hybrid Offline & Cloud',
          badge: 'SQLite Ready',
          body: 'Tetap transaksi lancar saat koneksi internet mati. Data '
              'disimpan aman lokal dan sinkron otomatis saat online kembali.',
          statusLabel: 'Auto-Sync Engine',
          statusValue: 'Aktif',
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.badge,
    required this.body,
    this.chips = const [],
    this.statusLabel,
    this.statusValue,
  });

  final IconData icon;
  final String title;
  final String badge;
  final String body;
  final List<String> chips;
  final String? statusLabel;
  final String? statusValue;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 34,
                  width: 34,
                  decoration: BoxDecoration(
                    color: AppColors.mint.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.mintDark),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: AppColors.slate,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(fontSize: 11.5, color: AppColors.slate, height: 1.4),
            ),
            if (chips.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final chip in chips)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        chip,
                        style: const TextStyle(fontSize: 9.5, color: AppColors.slate),
                      ),
                    ),
                ],
              ),
            ],
            if (statusLabel != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, size: 13, color: AppColors.mintDark),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        statusLabel!,
                        style: const TextStyle(fontSize: 10.5, color: AppColors.mintDark),
                      ),
                    ),
                    Text(
                      statusValue!,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.mintDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- langkah 2

class _TokenModelPage extends ConsumerStatefulWidget {
  const _TokenModelPage();

  @override
  ConsumerState<_TokenModelPage> createState() => _TokenModelPageState();
}

class _TokenModelPageState extends ConsumerState<_TokenModelPage> {
  double _trxPerDay = 30;
  final Set<String> _selectedModules = {'INVENTORY_MGMT'};

  @override
  Widget build(BuildContext context) {
    final catalogAsync = ref.watch(publicCatalogProvider);

    return catalogAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, __) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 36, color: AppColors.slate),
              const SizedBox(height: 10),
              const Text(
                'Tarif belum dapat dimuat',
                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.midnight),
              ),
              const SizedBox(height: 4),
              Text(
                'Periksa koneksi internet untuk melihat tarif token terbaru.\n$e',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: AppColors.slate, height: 1.4),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => ref.invalidate(publicCatalogProvider),
                child: const Text('Coba lagi', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ),
      data: (catalog) => _buildContent(catalog),
    );
  }

  Widget _buildContent(PublicCatalog catalog) {
    // Token transaksi = base per order sukses × estimasi transaksi 30 hari.
    final trxTokens = (_trxPerDay * 30).round() * catalog.baseTokenPerOrder;

    // Token modul = akumulasi cost fitur yang dipilih.
    final moduleTokens = catalog.features
        .where((f) => _selectedModules.contains(f.key))
        .fold<int>(0, (sum, f) => sum + f.cost);

    final totalTokens = trxTokens + moduleTokens;
    final cost = catalog.rupiahFor(totalTokens);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.midnight,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'PAY-AS-YOU-GO',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppColors.midnight,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Hanya Bayar Saat Berhasil Jual',
                style: TextStyle(
                  color: AppColors.cloudWhite,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tanpa biaya bulanan wajib. Kredit dipotong hanya ketika '
                'transaksi berhasil disinkronkan.',
                style: TextStyle(
                  color: AppColors.cloudWhite.withValues(alpha: 0.75),
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.mint.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.card_giftcard, size: 18, color: AppColors.mintDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bonus registrasi 100 token siap pakai',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.mintDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ---------------- Katalog tarif dari server ----------------
        Row(
          children: [
            const Text(
              'Katalog Tarif Token',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.midnight,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'Real-time',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.slate),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _RateRow(
          label: 'Transaksi berhasil (POS)',
          price: '${catalog.baseTokenPerOrder} Token',
          unit: 'per order',
        ),
        for (final feature in catalog.features)
          _RateRow(
            label: feature.name,
            price: '${feature.cost} Token',
            unit: 'per order sukses',
          ),
        const SizedBox(height: 16),

        // ---------------- Simulasi ----------------
        const Text(
          'Simulasi Pemakaian Token',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.midnight),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Estimasi transaksi kasir',
                      style: TextStyle(fontSize: 11.5, color: AppColors.slate),
                    ),
                    const Spacer(),
                    Text(
                      '${_trxPerDay.round()} trx/hari',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.midnight,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _trxPerDay,
                  min: 5,
                  max: 200,
                  divisions: 39,
                  activeColor: AppColors.mintDark,
                  label: '${_trxPerDay.round()}',
                  onChanged: (v) => setState(() => _trxPerDay = v),
                ),
                Text(
                  'Token transaksi (30 hari): $trxTokens Token',
                  style: const TextStyle(fontSize: 11, color: AppColors.slate),
                ),
                const Divider(height: 20),
                const Text(
                  'PILIHAN MODUL TAMBAHAN',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: AppColors.slate,
                  ),
                ),
                if (catalog.features.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Belum ada modul tambahan yang ditawarkan.',
                      style: TextStyle(fontSize: 11, color: AppColors.slate),
                    ),
                  )
                else
                  for (final feature in catalog.features)
                    CheckboxListTile(
                      value: _selectedModules.contains(feature.key),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          _selectedModules.add(feature.key);
                        } else {
                          _selectedModules.remove(feature.key);
                        }
                      }),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppColors.mintDark,
                      title: Text(feature.name, style: const TextStyle(fontSize: 11.5)),
                      secondary: Text(
                        '+${feature.cost}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate,
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // ---------------- Total ----------------
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.midnight,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TOTAL ESTIMASI BULANAN',
                style: TextStyle(
                  fontSize: 9.5,
                  letterSpacing: 0.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.cloudWhite.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$totalTokens Token',
                style: const TextStyle(
                  color: AppColors.mint,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Estimasi biaya ${_rupiah(cost)} · tarif ${_rupiah(catalog.tokenRate)}/token',
                style: TextStyle(
                  color: AppColors.cloudWhite.withValues(alpha: 0.75),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Rincian: transaksi $trxTokens'
                '${moduleTokens > 0 ? ' + modul $moduleTokens' : ''} token',
                style: TextStyle(
                  color: AppColors.cloudWhite.withValues(alpha: 0.55),
                  fontSize: 10,
                ),
              ),
              if (catalog.packages.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Paket termurah: ${_rupiah(catalog.bestPackageRate.round())}/token '
                  '(${catalog.packages.reduce((a, b) => a.pricePerToken <= b.pricePerToken ? a : b).name})',
                  style: TextStyle(
                    color: AppColors.cloudWhite.withValues(alpha: 0.55),
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Icon(Icons.verified_user_outlined, size: 18, color: AppColors.slate),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jaminan Audit Log Terbuka',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Setiap pemotongan token tercatat di tbl_logs dengan '
                        'Order ID, tipe, dan timestamp — dapat Anda periksa kapan saja.',
                        style: TextStyle(fontSize: 11, color: AppColors.slate, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _rupiah(num value) {
    final str = value.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }
}

class _RateRow extends StatelessWidget {
  const _RateRow({required this.label, required this.price, required this.unit});

  final String label;
  final String price;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 11.5)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.midnight,
                  ),
                ),
                Text(unit, style: const TextStyle(fontSize: 9, color: AppColors.slate)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
