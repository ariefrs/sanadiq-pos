import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/admin_table.dart';
import '../../core/widgets/filter_chips.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_pill.dart';

/// Notifikasi sistem & inbox merchant (broadcast ke outlet).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  String _filter = 'All Notifications';

  static const _options = [
    'All Notifications',
    'Zero-Token Alerts',
    'Top-Up Confirmations',
    'Admin Broadcasts',
    'Unread Only',
  ];

  static String _typeOf(String label) => switch (label) {
        'Zero-Token Alerts' => 'zero_token',
        'Top-Up Confirmations' => 'topup_confirmation',
        'Admin Broadcasts' => 'broadcast',
        'Unread Only' => 'unread',
        _ => 'all',
      };

  static String _typeLabel(String type) => switch (type) {
        'zero_token' => 'Zero-Token Alert',
        'topup_confirmation' => 'Top-Up Confirmation',
        'broadcast' => 'Admin Broadcast',
        _ => (type.isEmpty ? 'Notifikasi' : type),
      };

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsProvider(_typeOf(_filter)));

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Notifications & Merchant Inboxes',
          description: 'Kirim broadcast & pantau notifikasi inbox tiap merchant.',
          action: FilledButton.icon(
            icon: const Icon(Icons.campaign_outlined, size: 18),
            label: const Text('Compose Broadcast'),
            onPressed: () => _openCompose(),
          ),
        ),
        const SizedBox(height: 20),
        FilterChipRow(
          options: _options,
          selected: _filter,
          onSelected: (v) => setState(() => _filter = v),
        ),
        const SizedBox(height: 16),
        notificationsAsync.when(
          data: (items) => AdminTable(
            columns: const [
              DataColumn(label: Text('Recipient')),
              DataColumn(label: Text('Notification Type & Title')),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Sent')),
              DataColumn(label: Text('Action')),
            ],
            rows: [
              for (final n in items)
                DataRow(
                  cells: [
                    DataCell(Text(n.recipientName ?? '—')),
                    DataCell(Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_typeLabel(n.type), style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                        Text(n.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    )),
                    DataCell(StatusPill(
                      label: n.isUnread ? 'Unread' : 'Read',
                      tone: n.isUnread ? 'warning' : 'neutral',
                    )),
                    DataCell(Text(n.sentAt, style: const TextStyle(fontSize: 12))),
                    DataCell(IconButton(
                      icon: const Icon(Icons.send_outlined, size: 16),
                      tooltip: 'Kirim ulang',
                      onPressed: () => _showSnack('Kirim ulang belum tersedia.'),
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

  void _openCompose() {
    showDialog<void>(
      context: context,
      builder: (_) => const _ComposeBroadcastDialog(),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _ComposeBroadcastDialog extends ConsumerStatefulWidget {
  const _ComposeBroadcastDialog();

  @override
  ConsumerState<_ComposeBroadcastDialog> createState() => _ComposeBroadcastDialogState();
}

class _ComposeBroadcastDialogState extends ConsumerState<_ComposeBroadcastDialog> {
  final _titleCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final message = _messageCtrl.text.trim();
    if (title.isEmpty || message.isEmpty) {
      setState(() => _error = 'Judul dan pesan wajib diisi.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final count = await ref.read(adminRepositoryProvider).broadcast(title: title, message: message);
      ref.invalidate(notificationsProvider);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Broadcast terkirim ke $count penerima.')),
        );
      }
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
      title: const Text('Compose Broadcast'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Judul', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _messageCtrl,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Pesan', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            Text(
              'Dikirim ke seluruh Owner (role kasir) merchant aktif.',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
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
              : const Text('Kirim'),
        ),
      ],
    );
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