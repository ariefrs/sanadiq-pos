import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/admin_models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/kpi_card.dart';

/// Dashboard overview Super Admin: metrik sinkronisasi, token, dan top-up.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(dashboardProvider);
    final merchantsAsync = ref.watch(merchantsProvider('all'));

    return dashAsync.when(
      data: (d) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Overview Dashboard', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Ringkasan aktivitas sinkronisasi, token, dan pendapatan top-up.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          _KpiGrid(data: d),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final chart = _OrdersTokensChart(points: d.chart);
              final alerts = _TokenAlertsCard(merchantsAsync: merchantsAsync);
              if (!wide) {
                return Column(children: [chart, const SizedBox(height: 16), alerts]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: chart),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: alerts),
                ],
              );
            },
          ),
        ],
      ),
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator())),
      error: (e, _) => Center(child: Card(child: Padding(padding: const EdgeInsets.all(24), child: Text('Gagal memuat dashboard: $e')))),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1200 ? 4 : (width >= 760 ? 2 : 1);
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: columns == 1 ? 2.4 : 2.0,
          children: [
            KpiCard(
              label: 'Synced Today',
              value: _fmt(data.syncedToday),
              icon: Icons.cloud_done_outlined,
              accent: AppColors.success,
              subtitle: '${data.merchantsActive} merchant aktif',
            ),
            KpiCard(
              label: 'Synced Orders (14 hari)',
              value: _fmt(data.syncedOrders14d),
              icon: Icons.receipt_long_outlined,
              accent: AppColors.primary,
              subtitle: '${data.merchantsTotal} merchant terdaftar',
            ),
            KpiCard(
              label: 'Tokens Circulating',
              value: _fmt(data.tokensCirculating),
              icon: Icons.circle_outlined,
              accent: AppColors.secondary,
              subtitle: '${data.merchantsLow} low · ${data.merchantsDepleted} depleted',
            ),
            KpiCard(
              label: 'Top-Up Revenue This Month',
              value: 'Rp ${_fmtMoney(data.topupRevenueMonth)}',
              icon: Icons.trending_up,
              accent: AppColors.accent,
              subtitle: 'diverifikasi bulan ini',
            ),
          ],
        );
      },
    );
  }
}

class _OrdersTokensChart extends StatelessWidget {
  const _OrdersTokensChart({required this.points});

  final List<ChartPoint> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (points.isEmpty) {
      return _chartShell(theme, const Center(child: Text('Belum ada data sinkronisasi.')));
    }

    final ordersSpots = <FlSpot>[];
    final tokensSpots = <FlSpot>[];
    for (var i = 0; i < points.length; i++) {
      ordersSpots.add(FlSpot(i.toDouble(), points[i].orders.toDouble()));
      tokensSpots.add(FlSpot(i.toDouble(), points[i].tokens.toDouble()));
    }

    final maxY = _maxOf([...points.map((p) => p.orders), ...points.map((p) => p.tokens)]);

    return _chartShell(
      theme,
      LineChart(
        LineChartData(
          minY: 0,
          maxY: (maxY * 1.2).ceilToDouble(),
          lineBarsData: [
            LineChartBarData(
              spots: ordersSpots,
              isCurved: true,
              color: AppColors.primary,
              barWidth: 3,
              dotData: const FlDotData(show: true),
            ),
            LineChartBarData(
              spots: tokensSpots,
              isCurved: true,
              color: AppColors.accent,
              barWidth: 3,
              dotData: const FlDotData(show: true),
            ),
          ],
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (v, meta) => Text('${v.toInt()}', style: const TextStyle(fontSize: 10)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (v, meta) {
                  final idx = v.toInt();
                  if (idx < 0 || idx >= points.length) return const SizedBox.shrink();
                  final d = points[idx].date;
                  final label = d.length >= 10 ? d.substring(5).replaceAll('-', '/') : d;
                  return Padding(padding: const EdgeInsets.only(top: 4), child: Text(label, style: const TextStyle(fontSize: 10)));
                },
              ),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 1,
            getDrawingHorizontalLine: (v) => FlLine(color: theme.colorScheme.outlineVariant, strokeWidth: 0.5),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: const LineTouchData(enabled: true),
        ),
      ),
    );
  }

  Widget _chartShell(ThemeData theme, Widget child) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Synced Orders vs Token Deductions', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Row(
              children: [
                _legendDot(AppColors.primary, 'Orders'),
                const SizedBox(width: 12),
                _legendDot(AppColors.accent, 'Tokens'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(height: 240, width: double.infinity, child: child),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class _TokenAlertsCard extends StatelessWidget {
  const _TokenAlertsCard({required this.merchantsAsync});

  final AsyncValue<List<Merchant>> merchantsAsync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Token Balance Alerts', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Merchant dengan saldo mendekati 0 / habis.', style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            merchantsAsync.when(
              data: (merchants) {
                final low = merchants
                    .where((m) => m.isDepleted || m.billingStateLabel == 'low' || m.billingStateLabel == 'grace')
                    .toList()
                  ..sort((a, b) => a.tokenBalance.compareTo(b.tokenBalance));
                if (low.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: Text('Tidak ada merchant dengan saldo rendah.')),
                  );
                }
                return Column(
                  children: [
                    for (final m in low.take(5)) ...[
                      _AlertRow(name: m.name, code: m.code, balance: m.tokenBalance),
                      if (m != low.take(5).last) const Divider(height: 16),
                    ],
                  ],
                );
              },
              loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
              error: (e, _) => Text('Gagal: $e', style: theme.textTheme.bodySmall),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.name, required this.code, required this.balance});

  final String name;
  final String code;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final depleted = balance <= 0;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: theme.textTheme.titleSmall),
              Text(code, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        Text(
          '$balance token',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: depleted ? AppColors.error : AppColors.warning,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

int _maxOf(List<int> values) {
  if (values.isEmpty) return 1;
  var m = values.first;
  for (final v in values) {
    if (v > m) m = v;
  }
  return m > 0 ? m : 1;
}

String _fmt(int v) {
  final s = v.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

String _fmtMoney(String decimal) {
  final v = double.tryParse(decimal) ?? 0;
  return _fmt(v.round());
}