import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../history/transaction_history_screen.dart';
import '../reports/product_performance_screen.dart';
import '../tokens/token_stats_screen.dart';
import 'dashboard_repository.dart';
import 'report_export_screen.dart';
import 'widget_customize_screen.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _timeFormat = DateFormat('d MMM yyyy, HH:mm', 'id_ID');

const _ranges = <String, String>{
  'today': 'Hari Ini',
  '7d': '7 Hari',
  '30d': '30 Hari',
};

/// Sinyal muat-ulang Dashboard — dinaikkan saat tab Dashboard dibuka agar
/// angka (omzet/transaksi) langsung segar tanpa perlu tarik-turun manual.
final dashboardRefreshProvider = StateProvider<int>((ref) => 0);

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _range = 'today';
  DateTime _updatedAt = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dashboardProvider(_range));
    final auth = ref.watch(authControllerProvider);
    ref.listen<int>(dashboardRefreshProvider, (_, __) {
      setState(() => _updatedAt = DateTime.now());
      ref.invalidate(dashboardProvider(_range));
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analitik Bisnis'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              setState(() => _updatedAt = DateTime.now());
              ref.invalidate(dashboardProvider(_range));
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$e', textAlign: TextAlign.center),
          ),
        ),
        data: (d) {
          final layout = ref.watch(dashboardLayoutProvider).maybeWhen(
                data: (l) => l,
                orElse: () => const DashboardLayout(),
              );
          final compact = layout.density == 'compact';
          final gap = compact ? 8.0 : 12.0;

          final sections = <String, Widget>{
            'kpi': Column(
              children: [
                Row(
                  children: [
                    _KpiCard(
                      label: 'Total Omzet',
                      value: _currency.format(d.kpi.revenue),
                      hint: d.kpi.growthPct == null
                          ? 'tanpa pembanding'
                          : '${d.kpi.growthPct! >= 0 ? '+' : ''}${d.kpi.growthPct}% vs periode lalu',
                      icon: Icons.payments_outlined,
                      positive: (d.kpi.growthPct ?? 0) >= 0,
                    ),
                    const SizedBox(width: 8),
                    _KpiCard(
                      label: 'Transaksi',
                      value: '${d.kpi.orderCount}',
                      hint: 'Avg ${_currency.format(d.kpi.avgBasket)}',
                      icon: Icons.receipt_long_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _KpiCard(
                      label: 'Omzet / Jam',
                      value: _currency.format(d.kpi.avgPerHour),
                      hint: 'per jam operasional',
                      icon: Icons.speed,
                    ),
                    const SizedBox(width: 8),
                    _KpiCard(
                      label: 'Rasio Void',
                      value: '${d.kpi.voidRatio}%',
                      hint: '${d.kpi.voidCount} order',
                      icon: Icons.shield_outlined,
                      positive: d.kpi.voidRatio < 2,
                    ),
                  ],
                ),
              ],
            ),
            'payments': _SectionCard(
              title: 'Metode Pembayaran',
              child: d.payments.isEmpty
                  ? const _Empty('Belum ada transaksi pada periode ini.')
                  : Column(
                      children: [
                        _StackedBar(
                          segments: [
                            for (final p in d.payments) (p.percent, _paymentColor(p.method)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        for (final p in d.payments) _PaymentRow(payment: p),
                      ],
                    ),
            ),
            'channels': _SectionCard(
              title: 'Distribusi Kanal Pemesanan',
              child: d.channels.isEmpty
                  ? const _Empty('Belum ada data kanal.')
                  : Row(
                      children: [
                        for (final c in d.channels)
                          Expanded(
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.channel,
                                    style: const TextStyle(fontSize: 10.5, color: AppColors.slate),
                                  ),
                                  Text(
                                    '${c.percent.toStringAsFixed(0)}%',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.midnight,
                                    ),
                                  ),
                                  Text(
                                    '${c.orderCount} order',
                                    style: const TextStyle(fontSize: 10, color: AppColors.slate),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
            'hourly': _SectionCard(
              title: 'Trafik Jam Sibuk',
              child: d.hourly.isEmpty
                  ? const _Empty('Belum ada data jam.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 110, child: _HourlyChart(points: d.hourly)),
                        const SizedBox(height: 8),
                        ..._peakInsights(d.hourly),
                      ],
                    ),
            ),
            'products': _SectionCard(
              title: 'Performa Produk',
              child: d.topProducts.isEmpty
                  ? const _Empty('Belum ada produk terjual.')
                  : Column(
                      children: [
                        for (var i = 0; i < d.topProducts.length; i++)
                          _ProductRow(
                            index: i + 1,
                            product: d.topProducts[i],
                            onTap: d.topProducts[i].productId > 0
                                ? () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ProductPerformanceScreen(
                                          productId: d.topProducts[i].productId,
                                          initialRange: _range,
                                        ),
                                      ),
                                    )
                                : null,
                          ),
                      ],
                    ),
            ),
            'categories': _SectionCard(
              title: 'Performa per Kategori',
              child: d.categoryPerformance.isEmpty
                  ? const _Empty('Belum ada penjualan per kategori.')
                  : Column(
                      children: [
                        for (final c in d.categoryPerformance)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        c.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    Text(
                                      '${_currency.format(c.revenue)} · ${c.percent.toStringAsFixed(0)}%',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${c.qtySold} terjual · ${c.productCount} produk',
                                  style: const TextStyle(fontSize: 10, color: AppColors.slate),
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: (c.percent / 100).clamp(0, 1),
                                    minHeight: 6,
                                    backgroundColor: AppColors.surfaceMuted,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(AppColors.mintDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
            'stock': _SectionCard(
              title: 'Stok & Inventori',
              trailing: d.lowStock.isEmpty
                  ? null
                  : Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${d.lowStock.length} Item Kritis',
                        style: const TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
              child: Column(
                children: [
                  if (d.lowStock.isEmpty)
                    const _Empty('Semua stok di atas batas minimum.')
                  else
                    for (final s in d.lowStock)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                size: 15, color: AppColors.error),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                s.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            ),
                            Text(
                              '${s.stock.toStringAsFixed(1)} / ${s.minStock.toStringAsFixed(1)} ${s.unit}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                  const Divider(height: 16),
                  Row(
                    children: [
                      _MiniStat(
                        label: 'Masuk',
                        value: '+${d.stockIn.toStringAsFixed(1)}',
                        color: AppColors.mintDark,
                      ),
                      _MiniStat(
                        label: 'Keluar',
                        value: '−${d.stockOut.toStringAsFixed(1)}',
                        color: AppColors.slate,
                      ),
                      _MiniStat(
                        label: 'Waste',
                        value: '−${d.stockWaste.toStringAsFixed(1)}',
                        color: AppColors.error,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            'branches': _SectionCard(
              title: 'Kontribusi Cabang',
              child: d.branches.isEmpty
                  ? const _Empty('Belum ada data cabang.')
                  : Column(
                      children: [
                        for (final b in d.branches)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        b.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                    ),
                                    Text(
                                      '${_currency.format(b.total)} · ${b.percent.toStringAsFixed(0)}%',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: (b.percent / 100).clamp(0, 1),
                                    minHeight: 6,
                                    backgroundColor: AppColors.surfaceMuted,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(AppColors.mintDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
            'audit': _SectionCard(
              title: 'Audit Laci / Tutup Kasir',
              child: d.closings.isEmpty
                  ? const _Empty('Belum ada shift pada periode ini.')
                  : Column(
                      children: [
                        for (final c in d.closings)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Icon(
                                  c.isClosing ? Icons.lock_outline : Icons.lock_open,
                                  size: 15,
                                  color: c.isClosing ? AppColors.mintDark : AppColors.amberDark,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Shift ${c.shiftNumber} · ${c.cashierName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                ),
                                Text(
                                  c.discrepancy == 0
                                      ? 'Selisih Rp 0'
                                      : 'Selisih ${_currency.format(c.discrepancy)}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.discrepancy == 0
                                        ? AppColors.mintDark
                                        : AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
            'tokens': _SectionCard(
              title: 'Konsumsi Token',
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${d.tokenBalance} token',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.midnight,
                          ),
                        ),
                        const Text(
                          'saldo aktif saat ini',
                          style: TextStyle(fontSize: 10, color: AppColors.slate),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const TokenStatsScreen()),
                    ),
                    child: const Text('Statistik', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
          };

          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _updatedAt = DateTime.now());
              ref.invalidate(dashboardProvider(_range));
            },
            child: ListView(
              padding: EdgeInsets.all(compact ? 12 : 16),
              children: [
                Text(
                  (auth.merchant?['name'] as String?) ?? 'Merchant',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.midnight,
                  ),
                ),
                const Text(
                  'Laporan komprehensif transaksi, stok & performa operasional',
                  style: TextStyle(fontSize: 11.5, color: AppColors.slate),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 11, color: AppColors.slate),
                    const SizedBox(width: 4),
                    Text(
                      'Diperbarui ${_timeFormat.format(_updatedAt)} WIB',
                      style: const TextStyle(fontSize: 10, color: AppColors.slate),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final entry in _ranges.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(entry.value),
                          selected: _range == entry.key,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _range = entry.key),
                          labelStyle: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _range == entry.key ? AppColors.cloudWhite : AppColors.slate,
                          ),
                          selectedColor: AppColors.midnight,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.border),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: compact ? 10 : 14),

                // Render sesuai urutan & visibilitas pilihan pengguna.
                for (final id in layout.order)
                  if (layout.isVisible(id) && sections.containsKey(id)) ...[
                    sections[id]!,
                    SizedBox(height: gap),
                  ],

                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const ReportExportScreen()),
                  ),
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: const Text('Unduh Laporan Lengkap (Excel / PDF)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const WidgetCustomizeScreen()),
                    );
                    ref.invalidate(dashboardLayoutProvider);
                  },
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Kustomisasi Tampilan Kartu'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const TransactionHistoryScreen()),
                  ),
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text('Lihat Riwayat Transaksi'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Sorot 2 jam tersibuk sebagai rekomendasi operasional.
  List<Widget> _peakInsights(List<HourlyPoint> points) {
    final sorted = [...points]..sort((a, b) => b.orderCount.compareTo(a.orderCount));
    final peaks = sorted.take(2).where((p) => p.orderCount > 0).toList();
    if (peaks.isEmpty) return const [];

    return [
      for (final p in peaks)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              const Icon(Icons.trending_up, size: 13, color: AppColors.mintDark),
              const SizedBox(width: 5),
              Text(
                '${p.hour.toString().padLeft(2, '0')}:00',
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 6),
              Text(
                '${p.orderCount} order',
                style: const TextStyle(fontSize: 10.5, color: AppColors.slate),
              ),
            ],
          ),
        ),
    ];
  }

  static Color _paymentColor(String method) {
    final m = method.toLowerCase();
    if (m.contains('qris')) return AppColors.mintDark;
    if (m.contains('tunai') || m.contains('cash')) return AppColors.cyanDark;
    if (m.contains('transfer')) return AppColors.amberDark;
    return AppColors.slate;
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.hint,
    required this.icon,
    this.positive,
  });

  final String label;
  final String value;
  final String hint;
  final IconData icon;
  final bool? positive;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.midnight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: AppColors.cyan),
                const Spacer(),
                if (positive != null)
                  Icon(
                    positive! ? Icons.trending_up : Icons.trending_down,
                    size: 14,
                    color: positive! ? AppColors.mint : AppColors.amber,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.cloudWhite,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: AppColors.cloudWhite.withValues(alpha: 0.7),
                fontSize: 10,
              ),
            ),
            Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.cloudWhite.withValues(alpha: 0.5),
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _StackedBar extends StatelessWidget {
  const _StackedBar({required this.segments});

  final List<(double, Color)> segments;

  @override
  Widget build(BuildContext context) {
    final total = segments.fold<double>(0, (s, e) => s + e.$1);
    if (total <= 0) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 10,
        child: Row(
          children: [
            for (final seg in segments)
              Expanded(
                flex: math.max(1, (seg.$1 * 10).round()),
                child: Container(color: seg.$2),
              ),
          ],
        ),
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment});

  final PaymentMix payment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            height: 8,
            width: 8,
            decoration: BoxDecoration(
              color: _DashboardScreenState._paymentColor(payment.method),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              payment.method,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5),
            ),
          ),
          Text(
            '${payment.txCount} tx',
            style: const TextStyle(fontSize: 10, color: AppColors.slate),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 92,
            child: Text(
              _currency.format(payment.total),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 38,
            child: Text(
              '${payment.percent.toStringAsFixed(0)}%',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 10, color: AppColors.slate),
            ),
          ),
        ],
      ),
    );
  }
}

class _HourlyChart extends StatelessWidget {
  const _HourlyChart({required this.points});

  final List<HourlyPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxOrders = points.fold<int>(1, (m, p) => math.max(m, p.orderCount));
    final byHour = {for (final p in points) p.hour: p.orderCount};

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var h = 0; h < 24; h++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0.5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    height: math.max(2, ((byHour[h] ?? 0) / maxOrders) * 90),
                    decoration: BoxDecoration(
                      color: (byHour[h] ?? 0) == maxOrders && maxOrders > 1
                          ? AppColors.mintDark
                          : AppColors.midnight.withValues(alpha: 0.35),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.index, required this.product, this.onTap});

  final int index;
  final TopProduct product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            CircleAvatar(
              radius: 11,
              backgroundColor: AppColors.midnight,
              child: Text(
                '$index',
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: AppColors.cloudWhite,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${product.qtySold} terjual',
                    style: const TextStyle(fontSize: 9.5, color: AppColors.slate),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _currency.format(product.revenue),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${product.percent.toStringAsFixed(1)}% omzet',
                  style: const TextStyle(fontSize: 9, color: AppColors.slate),
                ),
              ],
            ),
            if (onTap != null) ...[
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.slate),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 9.5, color: AppColors.slate)),
          Text(
            value,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 11, color: AppColors.slate),
    );
  }
}
