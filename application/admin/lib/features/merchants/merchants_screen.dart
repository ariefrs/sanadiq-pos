import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/admin_models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/admin_table.dart';
import '../../core/widgets/filter_chips.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_pill.dart';

/// Kelola daftar merchant & saldo token mereka (role Super Admin).
class MerchantsScreen extends ConsumerStatefulWidget {
  const MerchantsScreen({super.key});

  @override
  ConsumerState<MerchantsScreen> createState() => _MerchantsScreenState();
}

class _MerchantsScreenState extends ConsumerState<MerchantsScreen> {
  String _filter = 'All Merchants';

  static const _options = ['All Merchants', 'Active', 'Low Token', 'Depleted', 'Suspended'];

  static String _statusOf(String label) => switch (label) {
        'Active' => 'active',
        'Low Token' => 'low',
        'Depleted' => 'depleted',
        'Suspended' => 'suspended',
        _ => 'all',
      };

  static String _statusLabel(Merchant m) {
    if (m.billingStateLabel == 'suspended') return 'Suspended';
    if (m.isDepleted) return 'Depleted';
    if (m.billingStateLabel == 'low' || m.billingStateLabel == 'grace') return 'Low Token';
    return 'Active';
  }

  @override
  Widget build(BuildContext context) {
    final merchantsAsync = ref.watch(merchantsProvider(_statusOf(_filter)));

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Merchants Management',
          description: 'Daftar merchant binaan beserta status saldo token.',
          action: IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(merchantsProvider),
          ),
        ),
        const SizedBox(height: 20),
        FilterChipRow(
          options: _options,
          selected: _filter,
          onSelected: (v) => setState(() => _filter = v),
        ),
        const SizedBox(height: 16),
        merchantsAsync.when(
          data: (merchants) => AdminTable(
            columns: const [
              DataColumn(label: Text('Merchant')),
              DataColumn(label: Text('Outlets')),
              DataColumn(label: Text('Token Balance')),
              DataColumn(label: Text('Last Sync')),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Actions')),
            ],
            rows: [
              for (final m in merchants)
                DataRow(
                  cells: [
                    DataCell(Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(m.code, style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                      ],
                    )),
                    DataCell(Text('${m.outlets}')),
                    DataCell(Text('${m.tokenBalance}')),
                    DataCell(Text(m.lastSyncAt ?? '—')),
                    DataCell(_statusPill(_statusLabel(m))),
                    DataCell(TextButton(
                      onPressed: () => _openLedger(m),
                      child: const Text('Manage'),
                    )),
                  ],
                ),
            ],
          ),
          loading: () => const _CenterLoading(),
          error: (e, _) => _ErrorBox(message: '$e'),
        ),
      ],
    );
  }

  Widget _statusPill(String status) {
    final tone = switch (status) {
      'Active' => 'success',
      'Low Token' => 'warning',
      'Depleted' => 'error',
      'Suspended' => 'neutral',
      _ => 'neutral',
    };
    return StatusPill(label: status, tone: tone);
  }

  void _openLedger(Merchant m) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _LedgerSheet(merchant: m),
    );
  }
}

class _CenterLoading extends StatelessWidget {
  const _CenterLoading();

  @override
  Widget build(BuildContext context) =>
      const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()));
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 32),
            const SizedBox(height: 8),
            Text('Gagal memuat data', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Dialog sesuaikan saldo token merchant.
class _AdjustTokensDialog extends ConsumerStatefulWidget {
  const _AdjustTokensDialog({required this.merchant});

  final Merchant merchant;

  @override
  ConsumerState<_AdjustTokensDialog> createState() => _AdjustTokensDialogState();
}

class _AdjustTokensDialogState extends ConsumerState<_AdjustTokensDialog> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = int.tryParse(_amountCtrl.text.trim());
    final note = _noteCtrl.text.trim();
    if (amount == null || amount == 0) {
      setState(() => _error = 'Masukkan jumlah token (positif/negatif).');
      return;
    }
    if (note.isEmpty) {
      setState(() => _error = 'Catatan wajib diisi (alasan audit).');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(adminRepositoryProvider).adjustTokens(
            widget.merchant.id,
            amount: amount,
            note: note,
            reference: 'ADJ-${DateTime.now().millisecondsSinceEpoch}',
          );
      ref.invalidate(merchantsProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text('Sesuaikan Token — ${widget.merchant.name}'),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Saldo saat ini: ${widget.merchant.tokenBalance} token',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: const InputDecoration(
                labelText: 'Jumlah token',
                hintText: 'positif = tambah, negatif = potong',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Catatan (alasan)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ... [
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Terapkan'),
        ),
      ],
    );
  }
}

/// Sheet ledger mutasi token (data asli dari tbl_logs).
class _LedgerSheet extends ConsumerWidget {
  const _LedgerSheet({required this.merchant});

  final Merchant merchant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final logsAsync = ref.watch(merchantLogsProvider(merchant.id));

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(merchant.name, style: theme.textTheme.headlineSmall),
                      Text(
                        '${merchant.code} · ${merchant.outlets} outlet · saldo ${merchant.tokenBalance} token',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Sesuaikan'),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => _AdjustTokensDialog(merchant: merchant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Token Mutation Ledger (tbl_logs)', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Expanded(
              child: logsAsync.when(
                data: (logs) => AdminTable(
                  columns: const [
                    DataColumn(label: Text('Mutasi')),
                    DataColumn(label: Text('Jumlah')),
                    DataColumn(label: Text('Saldo')),
                    DataColumn(label: Text('Referensi')),
                    DataColumn(label: Text('Waktu')),
                  ],
                  rows: [
                    for (final row in logs)
                      DataRow(cells: [
                        DataCell(Text(row.type)),
                        DataCell(Text(
                          row.amount > 0 ? '+${row.amount}' : '${row.amount}',
                          style: TextStyle(
                            color: row.amount >= 0 ? AppColors.success : AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        )),
                        DataCell(Text('${row.balanceBefore} → ${row.balanceAfter}')),
                        DataCell(Text(row.referenceId ?? '—', style: const TextStyle(fontSize: 12))),
                        DataCell(Text(row.createdAt, style: const TextStyle(fontSize: 12))),
                      ]),
                  ],
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Gagal memuat ledger: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}