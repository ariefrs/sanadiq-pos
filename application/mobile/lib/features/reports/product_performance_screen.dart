import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import 'product_performance_repository.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _dateFormat = DateFormat('d MMM', 'id_ID');
final _fullDate = DateFormat('d MMM yyyy', 'id_ID');
final _timeFormat = DateFormat('d MMM yyyy, HH:mm', 'id_ID');

const _ranges = <String, String>{
  'today': 'Hari Ini',
  '7d': '7 Hari',
  '30d': '30 Hari',
};

/// Halaman detail Performa Produk: header, ringkasan penjualan, tren harian,
/// rincian per outlet, dan kartu mutasi stok.
class ProductPerformanceScreen extends ConsumerStatefulWidget {
  const ProductPerformanceScreen({
    super.key,
    required this.productId,
    this.initialRange = '30d',
  });

  final int productId;
  final String initialRange;

  @override
  ConsumerState<ProductPerformanceScreen> createState() =>
      _ProductPerformanceScreenState();
}

class _ProductPerformanceScreenState
    extends ConsumerState<ProductPerformanceScreen> {
  late String _range = widget.initialRange;
  late int _productId = widget.productId;

  Future<void> _openProductPicker() async {
    final selected = await showModalBottomSheet<LocalProduct>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => const _ProductPickerSheet(),
    );
    if (selected != null && selected.id > 0) {
      setState(() => _productId = selected.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(
        productPerformanceProvider((productId: _productId, range: _range)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Performa Produk'),
        actions: [
          IconButton(
            tooltip: 'Pilih produk',
            onPressed: _openProductPicker,
            icon: const Icon(Icons.search),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(
                productPerformanceProvider((productId: _productId, range: _range))),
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
        data: (perf) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(
              productPerformanceProvider((productId: _productId, range: _range))),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _ProductSelectorBar(
                name: perf.header.namaProduct,
                onTap: _openProductPicker,
              ),
              const SizedBox(height: 12),
              _HeaderCard(header: perf.header),
              const SizedBox(height: 12),
              _RangeSelector(
                range: _range,
                onChanged: (r) => setState(() => _range = r),
              ),
              const SizedBox(height: 12),
              _SummaryGrid(summary: perf.summary),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Tren Harian',
                child: perf.trend.isEmpty
                    ? const _Empty('Belum ada penjualan pada periode ini.')
                    : _TrendSection(points: perf.trend),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Rincian per Outlet',
                child: perf.outlets.isEmpty
                    ? const _Empty('Belum ada data outlet.')
                    : Column(
                        children: [
                          for (final o in perf.outlets) _OutletRow(stat: o),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              _SectionCard(
                title: 'Kartu Mutasi Stok',
                child: perf.mutations.isEmpty
                    ? const _Empty('Belum ada mutasi stok pada periode ini.')
                    : Column(
                        children: [
                          for (final m in perf.mutations) _MutationRow(mutation: m),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductSelectorBar extends StatelessWidget {
  const _ProductSelectorBar({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.search, size: 20, color: AppColors.slate),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              const Icon(Icons.arrow_drop_down, size: 22, color: AppColors.slate),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductPickerSheet extends ConsumerStatefulWidget {
  const _ProductPickerSheet();

  @override
  ConsumerState<_ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends ConsumerState<_ProductPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final products =
        ref.watch(productsProvider((query: _query, categoryId: null)));

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (ctx, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari produk…',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _query = ''),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: products.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, __) =>
                  Center(child: Text('$e', textAlign: TextAlign.center)),
              data: (list) {
                final items = list.where((p) => p.id > 0 && p.isActive).toList();
                if (items.isEmpty) {
                  return const Center(child: Text('Tidak ada produk.'));
                }
                return ListView.separated(
                  controller: scrollController,
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final p = items[i];
                    return ListTile(
                      leading: const Icon(Icons.inventory_2_outlined, size: 20),
                      title: Text(p.namaProduct,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(_currency.format(p.harga)),
                      onTap: () => Navigator.pop(context, p),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.header});

  final ProductHeader header;

  @override
  Widget build(BuildContext context) {
    final lowStock = header.stok <= header.minStok;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.midnight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  header.namaProduct,
                  style: const TextStyle(
                    color: AppColors.cloudWhite,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: lowStock ? AppColors.amber : AppColors.mint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  lowStock
                      ? 'Stok menipis'
                      : 'Stok ${header.stok.toStringAsFixed(1)}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.midnight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (header.sku != null && header.sku!.isNotEmpty) header.sku!,
              'Harga ${_currency.format(header.harga)} / ${header.satuan}',
            ].join('   •   '),
            style: TextStyle(fontSize: 11, color: AppColors.cloudWhite.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _HeaderMiniStat(label: 'Stok', value: '${header.stok.toStringAsFixed(1)} ${header.satuan}'),
              const SizedBox(width: 16),
              _HeaderMiniStat(label: 'Min. Stok', value: header.minStok.toStringAsFixed(1)),
              const SizedBox(width: 16),
              _HeaderMiniStat(label: 'SKU', value: header.sku ?? '-'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderMiniStat extends StatelessWidget {
  const _HeaderMiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 9, color: AppColors.cloudWhite.withValues(alpha: 0.7))),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.cloudWhite)),
      ],
    );
  }
}

class _RangeSelector extends StatelessWidget {
  const _RangeSelector({required this.range, required this.onChanged});

  final String range;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final entry in _ranges.entries)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(entry.value),
              selected: range == entry.key,
              showCheckmark: false,
              onSelected: (_) => onChanged(entry.key),
              labelStyle: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: range == entry.key ? AppColors.cloudWhite : AppColors.slate,
              ),
              selectedColor: AppColors.midnight,
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppColors.border),
            ),
          ),
      ],
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary});

  final ProductPerformanceSummary summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(
          label: 'Terjual',
          value: '${summary.qtySold.toStringAsFixed(0)}',
          icon: Icons.shopping_bag_outlined,
        ),
        const SizedBox(width: 8),
        _StatCard(
          label: 'Omzet',
          value: _currency.format(summary.revenue),
          icon: Icons.payments_outlined,
        ),
        const SizedBox(width: 8),
        _StatCard(
          label: 'Transaksi',
          value: '${summary.orderCount}',
          icon: Icons.receipt_long_outlined,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.midnight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: AppColors.cyan),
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
            Text(label,
                style: TextStyle(fontSize: 10, color: AppColors.cloudWhite.withValues(alpha: 0.7))),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _TrendSection extends StatelessWidget {
  const _TrendSection({required this.points});

  final List<ProductTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final totalQty = points.fold<double>(0, (s, p) => s + p.qtySold);
    final totalRevenue = points.fold<double>(0, (s, p) => s + p.revenue);
    final avgQty = points.isEmpty ? 0.0 : totalQty / points.length;
    final peak = points.reduce((a, b) => a.qtySold >= b.qtySold ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kesimpulan periode.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.cyan,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InsightRow(
                label: 'Puncak penjualan',
                value:
                    '${_fullDate.format(DateTime.parse(peak.date))} — ${peak.qtySold.toStringAsFixed(0)} terjual',
              ),
              _InsightRow(
                label: 'Rata-rata harian',
                value: '${avgQty.toStringAsFixed(1)} terjual / hari',
              ),
              _InsightRow(
                label: 'Total periode',
                value:
                    '${totalQty.toStringAsFixed(0)} terjual • ${_currency.format(totalRevenue)}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(height: 150, child: _TrendChart(points: points)),
        const SizedBox(height: 8),
        const Divider(),
        const SizedBox(height: 4),
        // Rincian kuantitas & omzet per hari.
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text('Tanggal',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.slate)),
              ),
              Text('Terjual',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.slate)),
              SizedBox(width: 20),
              Text('Omzet',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.slate)),
            ],
          ),
        ),
        for (final p in points) _TrendDayRow(point: p),
      ],
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(fontSize: 11, color: AppColors.cyanDark)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _TrendDayRow extends StatelessWidget {
  const _TrendDayRow({required this.point});

  final ProductTrendPoint point;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(_fullDate.format(DateTime.parse(point.date)),
                style: const TextStyle(fontSize: 11)),
          ),
          Text('${point.qtySold.toStringAsFixed(0)}×',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(width: 20),
          SizedBox(
            width: 88,
            child: Text(
              _currency.format(point.revenue),
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.points});

  final List<ProductTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxQty = points.fold<double>(1, (m, p) => math.max(m, p.qtySold));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final p in points)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    p.qtySold >= 10 ? p.qtySold.toStringAsFixed(0) : p.qtySold.toStringAsFixed(1),
                    maxLines: 1,
                    style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w700, color: AppColors.slate),
                  ),
                  const SizedBox(height: 2),
                  Flexible(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        height: 40 + ((p.qtySold / maxQty) * 60),
                        decoration: BoxDecoration(
                          color: p.qtySold == maxQty
                              ? AppColors.mintDark
                              : AppColors.midnight.withValues(alpha: 0.35),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _shortDate(p.date),
                    style: const TextStyle(fontSize: 9, color: AppColors.slate),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _shortDate(String iso) {
    final d = DateTime.tryParse(iso);
    return d == null ? iso : _dateFormat.format(d);
  }
}

class _OutletRow extends StatelessWidget {
  const _OutletRow({required this.stat});

  final ProductOutletStat stat;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stat.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                Text('${stat.qtySold.toStringAsFixed(0)} terjual',
                    style: const TextStyle(fontSize: 10, color: AppColors.slate)),
              ],
            ),
          ),
          Text(_currency.format(stat.revenue),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _MutationRow extends StatelessWidget {
  const _MutationRow({required this.mutation});

  final ProductStockMutation mutation;

  @override
  Widget build(BuildContext context) {
    final (label, fill, fg) = _mutationStyle(mutation);
    final signedQty = mutation.qty >= 0
        ? '+${mutation.qty.toStringAsFixed(1)}'
        : '−${(-mutation.qty).toStringAsFixed(1)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(6)),
            child: Text(label,
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: fg)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_timeFormat.format(mutation.createdAt),
                    style: const TextStyle(fontSize: 10, color: AppColors.slate)),
                if (mutation.outletName.isNotEmpty)
                  Text(mutation.outletName,
                      style: const TextStyle(fontSize: 9, color: AppColors.slate)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(signedQty,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg)),
              Text('Saldo ${mutation.balanceAfter.toStringAsFixed(1)}',
                  style: const TextStyle(fontSize: 9, color: AppColors.slate)),
            ],
          ),
        ],
      ),
    );
  }

  (String, Color, Color) _mutationStyle(ProductStockMutation m) {
    switch (m.source) {
      case 1:
        return ('Penjualan', AppColors.surfaceMuted, AppColors.slate);
      case 2:
        return ('Pembelian', AppColors.success.withValues(alpha: 0.12), AppColors.success);
      case 3:
        return ('Opname', AppColors.cyan, AppColors.cyanDark);
      case 4:
        return ('Susut', AppColors.errorContainer, AppColors.error);
      default:
        if (m.type == 0) {
          return ('Masuk', AppColors.success.withValues(alpha: 0.12), AppColors.success);
        }
        if (m.type == 2) {
          return ('Penyesuaian', AppColors.cyan, AppColors.cyanDark);
        }
        return ('Keluar', AppColors.surfaceMuted, AppColors.slate);
    }
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 11, color: AppColors.slate));
  }
}