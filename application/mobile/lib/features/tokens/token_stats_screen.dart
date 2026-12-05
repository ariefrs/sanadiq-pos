import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../topup/topup_packages_screen.dart';
import 'token_logs_screen.dart';
import 'token_repository.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _dayFormat = DateFormat('d MMM', 'id_ID');
final _compact = NumberFormat.compact(locale: 'id_ID');

const _ranges = <String, String>{
  '7d': '7 Hari Terakhir',
  '30d': '30 Hari Terakhir',
  'month': 'Bulan Ini',
};

class TokenStatsScreen extends ConsumerStatefulWidget {
  const TokenStatsScreen({super.key});

  @override
  ConsumerState<TokenStatsScreen> createState() => _TokenStatsScreenState();
}

class _TokenStatsScreenState extends ConsumerState<TokenStatsScreen> {
  String _range = '30d';
  int _metric = 0; // 0 = kuota terpakai, 1 = saldo masuk, 2 = permintaan

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(tokenStatsProvider(_range));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik Token'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(tokenStatsProvider(_range)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: stats.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$e', textAlign: TextAlign.center),
          ),
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(tokenStatsProvider(_range)),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Statistik Penggunaan Token',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.midnight),
              ),
              const Text(
                'Analitik konsumsi kredit POS & sinkronisasi log',
                style: TextStyle(fontSize: 11.5, color: AppColors.slate),
              ),
              const SizedBox(height: 12),

              // Filter rentang
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in _ranges.entries)
                    ChoiceChip(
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
                ],
              ),
              const SizedBox(height: 16),

              // Grafik tren
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Tren Konsumsi Kredit',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${data.days} Hari',
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (final m in const ['Kuota', 'Saldo', 'Permintaan'])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(m),
                                selected: _metric == const ['Kuota', 'Saldo', 'Permintaan'].indexOf(m),
                                showCheckmark: false,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(
                                  () => _metric = const ['Kuota', 'Saldo', 'Permintaan'].indexOf(m),
                                ),
                                labelStyle: const TextStyle(fontSize: 10.5),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 150,
                        child: _BarChart(daily: data.daily, metric: _metric),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _Kpi(
                            label: 'Permintaan',
                            value: _compact.format(data.totalOrders),
                            hint: '${data.entries} entri log',
                          ),
                          _Kpi(
                            label: 'Gagal',
                            value: '${data.failureRate}%',
                            hint: '${data.cancelledOrders} dibatalkan',
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _Kpi(
                            label: 'Token Terpakai',
                            value: _compact.format(data.tokensUsed),
                            hint: 'unit',
                          ),
                          _Kpi(
                            label: 'Saldo',
                            value: _compact.format(data.tokenBalance),
                            hint: 'token aktif',
                            accent: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Burn rate
              Container(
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
                        const Icon(Icons.bolt, color: AppColors.cloudWhite, size: 18),
                        const SizedBox(width: 6),
                        const Text(
                          'Efisiensi Biaya & Burn Rate',
                          style: TextStyle(
                            color: AppColors.cloudWhite,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        if (data.tokensPerDay > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.mint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${data.tokensPerDay.toStringAsFixed(1)}/hari',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onAccent,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.cloudWhite.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DarkRow(
                            label: 'Burn Rate Harian',
                            value: '~${data.tokensPerDay.toStringAsFixed(0)} token / hari',
                          ),
                          const SizedBox(height: 6),
                          _DarkRow(
                            label: 'Ketahanan Kuota',
                            value: data.daysRemaining == null
                                ? 'Belum ada pemakaian'
                                : 'Aman hingga ${data.daysRemaining} hari',
                            highlight: data.daysRemaining != null && data.daysRemaining! > 7,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Estimasi Biaya Harian',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.cloudWhite.withValues(alpha: 0.7),
                                ),
                              ),
                              Text(
                                _currency.format(data.estimatedDailyCost),
                                style: const TextStyle(
                                  color: AppColors.cloudWhite,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const TopupPackagesScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.add_card, size: 16),
                          label: const Text('Top-Up', style: TextStyle(fontSize: 12)),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Distribusi modul
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Distribusi Penggunaan Modul',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      if (data.distribution.isEmpty)
                        const Text(
                          'Belum ada pemakaian token pada rentang ini.',
                          style: TextStyle(fontSize: 11.5, color: AppColors.slate),
                        )
                      else
                        for (final item in data.distribution) ...[
                          _DistributionBar(item: item),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const TokenLogsScreen()),
                ),
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: const Text('Lihat Log Mutasi Token'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.daily, required this.metric});

  final List<TokenDaily> daily;
  final int metric;

  double _valueOf(TokenDaily d) => switch (metric) {
        1 => d.tokensAdded.toDouble(),
        2 => d.entries.toDouble(),
        _ => d.tokensUsed.toDouble(),
      };

  @override
  Widget build(BuildContext context) {
    if (daily.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada data pada rentang ini.',
          style: TextStyle(fontSize: 11.5, color: AppColors.slate),
        ),
      );
    }

    final values = daily.map(_valueOf).toList();
    final maxValue = values.reduce(math.max);
    final safeMax = maxValue <= 0 ? 1.0 : maxValue;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Label sumbu Y
        SizedBox(
          width: 34,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_short(safeMax), style: const TextStyle(fontSize: 8.5, color: AppColors.slate)),
              Text(_short(safeMax / 2), style: const TextStyle(fontSize: 8.5, color: AppColors.slate)),
              const Text('0', style: TextStyle(fontSize: 8.5, color: AppColors.slate)),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    // Gridline
                    Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < 3; i++)
                          Container(height: 1, color: AppColors.border.withValues(alpha: 0.6)),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < daily.length; i++)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 1.5),
                              child: Container(
                                height: math.max(
                                  2,
                                  (values[i] / safeMax) * 110,
                                ),
                                decoration: BoxDecoration(
                                  color: metric == 0
                                      ? AppColors.mintDark
                                      : metric == 1
                                          ? AppColors.cyanDark
                                          : AppColors.midnight,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (var i = 0; i < daily.length; i++)
                    if (i % math.max(1, (daily.length / 4).ceil()) == 0)
                      Expanded(
                        child: Text(
                          _dayFormat.format(daily[i].date),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 8, color: AppColors.slate),
                        ),
                      )
                    else
                      const Spacer(),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _short(double value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}jt';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}rb';
    return value.toStringAsFixed(0);
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.label,
    required this.value,
    required this.hint,
    this.accent = false,
  });

  final String label;
  final String value;
  final String hint;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: accent ? AppColors.mint.withValues(alpha: 0.12) : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 9.5, color: AppColors.slate)),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: accent ? AppColors.mintDark : AppColors.midnight,
              ),
            ),
            Text(hint, style: const TextStyle(fontSize: 9, color: AppColors.slate)),
          ],
        ),
      ),
    );
  }
}

class _DarkRow extends StatelessWidget {
  const _DarkRow({required this.label, required this.value, this.highlight = false});

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.cloudWhite.withValues(alpha: 0.7),
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: highlight ? AppColors.amber : AppColors.cloudWhite,
          ),
        ),
      ],
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({required this.item});

  final TokenDistribution item;

  @override
  Widget build(BuildContext context) {
    final color = switch (item.module) {
      'POS' => AppColors.mintDark,
      'MODULE' => AppColors.cyanDark,
      'TOPUP' => AppColors.mint,
      'ADJUST' => AppColors.amberDark,
      _ => AppColors.slate,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              height: 8,
              width: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '${item.tokensUsed} Token',
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 6),
            Text(
              '${item.percent}%',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: item.percent / 100,
            minHeight: 6,
            backgroundColor: AppColors.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
