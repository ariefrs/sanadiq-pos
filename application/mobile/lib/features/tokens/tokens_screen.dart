import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../topup/topup_packages_screen.dart';
import 'token_logs_screen.dart';
import 'token_stats_screen.dart';

final featureCatalogProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/settings/catalog');
  return (res['data'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
});

final tokenLogsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/merchants/me/logs', query: {'limit': 25});
  return (res['data'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
});

class TokensScreen extends ConsumerStatefulWidget {
  const TokensScreen({super.key});

  @override
  ConsumerState<TokensScreen> createState() => _TokensScreenState();
}

class _TokensScreenState extends ConsumerState<TokensScreen> {
  bool _busy = false;

  Future<void> _activate(String featureKey) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).post('/settings/$featureKey/activate');
      ref.invalidate(featureCatalogProvider);
      ref.invalidate(billingProvider);
      ref.invalidate(activeFeaturesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fitur diaktifkan. Biaya ditagih per order sukses.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deactivate(String featureKey) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).post('/settings/$featureKey/deactivate');
      ref.invalidate(featureCatalogProvider);
      ref.invalidate(activeFeaturesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fitur dinonaktifkan.')));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Buka alur top-up manual: pilih paket -> instruksi transfer -> unggah bukti.
  Future<void> _topUp() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const TopupPackagesScreen()),
    );
    if (!mounted) return;
    ref.invalidate(billingProvider);
    ref.invalidate(tokenLogsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final billing = ref.watch(billingProvider);
    final catalog = ref.watch(featureCatalogProvider);
    final logs = ref.watch(tokenLogsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Token & Fitur'),
        actions: [
          IconButton(
            onPressed: _busy ? null : _topUp,
            icon: const Icon(Icons.add_card),
            tooltip: 'Top-up token',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(billingProvider);
          ref.invalidate(featureCatalogProvider);
          ref.invalidate(activeFeaturesProvider);
          ref.invalidate(tokenLogsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            billing.when(
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (e, __) => Card(
                child: Padding(padding: const EdgeInsets.all(16), child: Text('$e')),
              ),
              data: (data) {
                final state = BillingState.fromValue(data['billing_state'] as int?);
                return Container(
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
                          const Text(
                            'Saldo Token',
                            style: TextStyle(color: AppColors.cloudWhite, fontSize: 13),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: state.background,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(state.icon, size: 13, color: state.foreground),
                                const SizedBox(width: 4),
                                Text(
                                  state.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: state.foreground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${data['token_balance'] ?? 0}',
                        style: const TextStyle(
                          color: AppColors.cloudWhite,
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Batas utang ${data['token_debt_limit'] ?? 0} token · '
                        'sisa ${data['debt_remaining'] ?? 0} token sebelum suspend',
                        style: TextStyle(
                          color: AppColors.cloudWhite.withValues(alpha: 0.7),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const TokenStatsScreen()),
                    ),
                    icon: const Icon(Icons.insights_outlined, size: 17),
                    label: const Text('Statistik', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const TokenLogsScreen()),
                    ),
                    icon: const Icon(Icons.receipt_long_outlined, size: 17),
                    label: const Text('Log Mutasi', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const _SectionTitle('Fitur Modular'),
            const SizedBox(height: 8),
            catalog.when(
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
              error: (e, __) => Text('$e'),
              data: (list) => Column(
                children: [
                  for (final feature in list)
                    _FeatureTile(
                      feature: feature,
                      busy: _busy,
                      onActivate: () => _activate(feature['feature_key'] as String),
                      onDeactivate: () => _deactivate(feature['feature_key'] as String),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _SectionTitle('Riwayat Mutasi Token'),
            const SizedBox(height: 8),
            logs.when(
              loading: () => const SizedBox.shrink(),
              error: (e, __) => Text('$e'),
              data: (list) {
                if (list.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Belum ada mutasi token.', style: TextStyle(color: AppColors.slate)),
                  );
                }
                return Column(
                  children: [
                    for (final log in list)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: Icon(
                          (log['amount'] as int? ?? 0) >= 0 ? Icons.arrow_downward : Icons.arrow_upward,
                          color: (log['amount'] as int? ?? 0) >= 0 ? AppColors.mintDark : AppColors.slate,
                          size: 18,
                        ),
                        title: Text(
                          (log['description'] as String?) ?? '-',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${log['type']} · saldo ${log['balance_after']}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: Text(
                          '${log['amount']}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: (log['amount'] as int? ?? 0) >= 0 ? AppColors.mintDark : AppColors.error,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.feature,
    required this.busy,
    required this.onActivate,
    required this.onDeactivate,
  });

  final Map<String, dynamic> feature;
  final bool busy;
  final VoidCallback onActivate;
  final VoidCallback onDeactivate;

  @override
  Widget build(BuildContext context) {
    final enabled = (feature['is_enabled'] as int? ?? 0) == 1;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              enabled ? Icons.check_circle : Icons.lock_outline,
              color: enabled ? AppColors.mintDark : AppColors.slate,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (feature['name'] as String?) ?? '-',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${feature['fee_per_order']} token / order sukses',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.slate),
                  ),
                ],
              ),
            ),
            if (enabled)
              TextButton(
                onPressed: busy ? null : onDeactivate,
                child: const Text('Nonaktifkan', style: TextStyle(fontSize: 12, color: AppColors.error)),
              )
            else
              FilledButton(
                onPressed: busy ? null : onActivate,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(88, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text('Aktifkan', style: TextStyle(fontSize: 12)),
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
