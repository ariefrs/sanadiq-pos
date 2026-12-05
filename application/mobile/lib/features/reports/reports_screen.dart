import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _dateFormat = DateFormat('dd MMM HH:mm', 'id_ID');

final salesSummaryProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.get('/reports/sales');
});

final topProductsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/reports/top-products', query: {'limit': 5});
  return (res['data'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
});

final localOrdersProvider = FutureProvider.autoDispose<List<LocalOrder>>((ref) async {
  return ref.watch(databaseProvider).recentOrders(limit: 30);
});

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(salesSummaryProvider);
    final topProducts = ref.watch(topProductsProvider);
    final orders = ref.watch(localOrdersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan'),
        actions: [
          IconButton(
            onPressed: () {
              ref.invalidate(salesSummaryProvider);
              ref.invalidate(topProductsProvider);
              ref.invalidate(localOrdersProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          summary.when(
            loading: () => const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, __) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off, color: AppColors.slate),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Ringkasan server tidak tersedia (offline). Data lokal tetap dapat dilihat.',
                        style: const TextStyle(fontSize: 12, color: AppColors.slate),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            data: (data) {
              final s = (data['summary'] as Map<String, dynamic>?) ?? const {};
              return Row(
                children: [
                  _StatCard(
                    label: 'Penjualan',
                    value: _currency.format((s['gross_sales'] as num?)?.toDouble() ?? 0),
                    icon: Icons.payments_outlined,
                  ),
                  const SizedBox(width: 10),
                  _StatCard(
                    label: 'Transaksi',
                    value: '${s['order_count'] ?? 0}',
                    icon: Icons.receipt_long_outlined,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          const _SectionTitle('Produk Terlaris'),
          const SizedBox(height: 8),
          topProducts.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const Text(
              'Belum tersedia offline.',
              style: TextStyle(fontSize: 12, color: AppColors.slate),
            ),
            data: (list) {
              if (list.isEmpty) {
                return const Text(
                  'Belum ada penjualan.',
                  style: TextStyle(fontSize: 12, color: AppColors.slate),
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < list.length; i++)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.midnight,
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              color: AppColors.cloudWhite,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        title: Text(
                          (list[i]['nama_product'] as String?) ?? '-',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                        trailing: Text(
                          '${list[i]['qty_sold']}x',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          const _SectionTitle('Transaksi Terakhir (lokal)'),
          const SizedBox(height: 8),
          orders.when(
            loading: () => const SizedBox.shrink(),
            error: (e, __) => Text('$e'),
            data: (list) {
              if (list.isEmpty) {
                return const Text(
                  'Belum ada transaksi di perangkat ini.',
                  style: TextStyle(fontSize: 12, color: AppColors.slate),
                );
              }
              return Column(
                children: [
                  for (final order in list)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.orderNo,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.midnight,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_dateFormat.format(order.tglOrder)} · ${order.pembayaranVia}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.slate),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _currency.format(order.total),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.midnight,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                _SyncChip(status: order.syncStatus),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SyncChip extends StatelessWidget {
  const _SyncChip({required this.status});

  final int status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      1 => ('Tersinkron', AppColors.mint),
      2 => ('Konflik', AppColors.error),
      _ => ('Menunggu', AppColors.amber),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: AppColors.midnight,
        ),
      ),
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.midnight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.cyan, size: 18),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.cloudWhite,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: AppColors.cloudWhite.withValues(alpha: 0.7),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.midnight),
    );
  }
}
