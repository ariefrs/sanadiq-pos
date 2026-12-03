import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import 'token_repository.dart';

final _dateFormat = DateFormat('d MMM yyyy, HH:mm', 'id_ID');

const _filters = <String, String>{
  'all': 'Semua',
  'batch_order_deduction': 'Pemakaian POS',
  'topup': 'Top-Up',
  'feature_activation': 'Modul',
  'adjustment': 'Penyesuaian',
};

class TokenLogsScreen extends ConsumerStatefulWidget {
  const TokenLogsScreen({super.key});

  @override
  ConsumerState<TokenLogsScreen> createState() => _TokenLogsScreenState();
}

class _TokenLogsScreenState extends ConsumerState<TokenLogsScreen> {
  String _type = 'all';
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logs = ref.watch(tokenLogsProvider(_type));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Mutasi Token'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(tokenLogsProvider(_type)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter tipe
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                for (final entry in _filters.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: _type == entry.key,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _type = entry.key),
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _type == entry.key ? AppColors.cloudWhite : AppColors.slate,
                      ),
                      selectedColor: AppColors.midnight,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.border),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari No. Order / referensi…',
                prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.slate),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: logs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, __) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('$e', textAlign: TextAlign.center),
                ),
              ),
              data: (page) {
                final entries = _query.isEmpty
                    ? page.entries
                    : page.entries
                        .where((e) =>
                            (e.referenceId ?? '').toLowerCase().contains(_query.toLowerCase()) ||
                            e.description.toLowerCase().contains(_query.toLowerCase()))
                        .toList();

                if (entries.isEmpty) {
                  return const Center(
                    child: Text(
                      'Belum ada mutasi token.',
                      style: TextStyle(fontSize: 12, color: AppColors.slate),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: entries.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    if (index == entries.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Menampilkan ${entries.length} dari ${page.total} entri',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, color: AppColors.slate),
                        ),
                      );
                    }
                    return _LogCard(entry: entries[index]);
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

class _LogCard extends StatelessWidget {
  const _LogCard({required this.entry});

  final TokenLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (entry.module) {
      'POS' => (Icons.point_of_sale_outlined, AppColors.mintDark),
      'TOPUP' => (Icons.add_card, AppColors.mintDark),
      'MODULE' => (Icons.extension_outlined, AppColors.cyanDark),
      'ADJUST' => (Icons.tune, AppColors.amberDark),
      'BONUS' => (Icons.card_giftcard, AppColors.mintDark),
      _ => (Icons.receipt_long_outlined, AppColors.slate),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 32,
                  width: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 17, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.label.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                          color: AppColors.midnight,
                        ),
                      ),
                      if (entry.referenceId != null)
                        Text(
                          '#${entry.referenceId}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, color: AppColors.slate),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${entry.isCredit ? '+' : ''}${entry.amount} Token',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: entry.isCredit ? AppColors.mintDark : AppColors.midnight,
                      ),
                    ),
                    Text(
                      'Saldo: ${entry.balanceAfter}',
                      style: const TextStyle(fontSize: 9.5, color: AppColors.slate),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              entry.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.slate, height: 1.35),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.schedule, size: 11, color: AppColors.slate),
                const SizedBox(width: 4),
                Text(
                  _dateFormat.format(entry.createdAt),
                  style: const TextStyle(fontSize: 9.5, color: AppColors.slate),
                ),
                if (entry.actorName != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.person_outline, size: 11, color: AppColors.slate),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      entry.actorName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 9.5, color: AppColors.slate),
                    ),
                  ),
                ],
                const Spacer(),
                Text(
                  entry.hash.replaceFirst('fastify:sha256_', 'sha256:'),
                  style: TextStyle(
                    fontSize: 8.5,
                    fontFamily: 'monospace',
                    color: AppColors.slate.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
