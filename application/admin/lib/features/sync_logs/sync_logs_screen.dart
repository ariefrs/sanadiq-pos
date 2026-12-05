import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/admin_models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/admin_table.dart';
import '../../core/widgets/filter_chips.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_pill.dart';

/// Log sinkronisasi batch order offline & telemetri sinkron.
class SyncLogsScreen extends ConsumerStatefulWidget {
  const SyncLogsScreen({super.key});

  @override
  ConsumerState<SyncLogsScreen> createState() => _SyncLogsScreenState();
}

class _SyncLogsScreenState extends ConsumerState<SyncLogsScreen> {
  String _filter = 'All Logs';

  static const _options = ['All Logs', 'Completed', 'Void', 'Duplicate Ignored'];

  static String _statusOf(String label) => switch (label) {
        'Completed' => 'completed',
        'Void' => 'void',
        'Duplicate Ignored' => 'duplicate',
        _ => 'all',
      };

  static String _statusLabel(SyncLog l) {
    if (l.syncStatus == 2) return 'Duplicate Ignored';
    if (l.orderStatus == 9) return 'Void';
    return 'Completed';
  }

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(syncLogsProvider(_statusOf(_filter)));

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const PageHeader(
          title: 'Offline Sync & Batch Order Logs',
          description: 'Telemetri sinkronisasi batch order dari perangkat kasir offline.',
        ),
        const SizedBox(height: 20),
        FilterChipRow(options: _options, selected: _filter, onSelected: (v) => setState(() => _filter = v)),
        const SizedBox(height: 16),
        logsAsync.when(
          data: (logs) => AdminTable(
            columns: const [
              DataColumn(label: Text('Client UUID')),
              DataColumn(label: Text('Merchant & Device')),
              DataColumn(label: Text('Total (IDR)')),
              DataColumn(label: Text('Order Status')),
              DataColumn(label: Text('Token')),
              DataColumn(label: Text('Offline vs Server Sync')),
              DataColumn(label: Text('Actions')),
            ],
            rows: [
              for (final l in logs)
                DataRow(
                  cells: [
                    DataCell(Text(
                      l.clientUuid.length > 18 ? '${l.clientUuid.substring(0, 18)}…' : l.clientUuid,
                      style: const TextStyle(fontSize: 12, fontFamily: 'Inter'),
                    )),
                    DataCell(Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(l.merchantName, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(l.deviceCode ?? '—', style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                      ],
                    )),
                    DataCell(Text('Rp ${_fmt(l.total.round())}')),
                    DataCell(_statusPill(_statusLabel(l))),
                    DataCell(Text(
                      l.tokenDeducted == 0 ? '—' : '-${l.tokenDeducted}',
                      style: TextStyle(
                        color: l.tokenDeducted > 0 ? AppColors.accent : AppColors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    )),
                    DataCell(Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('offline ${l.offlineAt ?? '—'}', style: const TextStyle(fontSize: 11)),
                        Text('${l.deviceCode ?? 'device'} · order #${l.orderId}',
                            style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                      ],
                    )),
                    DataCell(IconButton(
                      icon: const Icon(Icons.content_copy, size: 16),
                      tooltip: 'Salin UUID',
                      onPressed: () => _copyUuid(l.clientUuid),
                    )),
                  ],
                ),
            ],
          ),
          loading: () => const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator())),
          error: (e, _) => _ErrorBox(message: '$e'),
        ),
      ],
    );
  }

  Widget _statusPill(String status) {
    final tone = switch (status) {
      'Completed' => 'success',
      'Void' => 'neutral',
      'Duplicate Ignored' => 'warning',
      _ => 'neutral',
    };
    return StatusPill(label: status, tone: tone);
  }

  static String _fmt(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  void _copyUuid(String uuid) async {
    await Clipboard.setData(ClipboardData(text: uuid));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('UUID disalin ke clipboard')));
    }
  }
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