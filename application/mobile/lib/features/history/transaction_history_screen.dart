import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import 'print_preview_screen.dart';
import 'receipt_detail_screen.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _timeFormat = DateFormat('HH:mm', 'id_ID');
final _dateFormat = DateFormat('d MMM yyyy', 'id_ID');

/// Rentang tanggal aktif pada halaman riwayat.
class HistoryRange {
  const HistoryRange({required this.label, required this.from, required this.to});

  final String label;
  final DateTime from;
  final DateTime to;

  static HistoryRange today() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    return HistoryRange(label: 'Hari ini', from: start, to: now);
  }

  static HistoryRange yesterday() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 1));
    return HistoryRange(
      label: 'Kemarin',
      from: start,
      to: DateTime(now.year, now.month, now.day).subtract(const Duration(milliseconds: 1)),
    );
  }

  static HistoryRange lastDays(int days) {
    final now = DateTime.now();
    return HistoryRange(
      label: '$days Hari',
      from: now.subtract(Duration(days: days)),
      to: now,
    );
  }

  static HistoryRange custom(DateTime from, DateTime to) => HistoryRange(
        label: '${_dateFormat.format(from)} – ${_dateFormat.format(to)}',
        from: DateTime(from.year, from.month, from.day),
        to: DateTime(to.year, to.month, to.day, 23, 59, 59),
      );
}

final historyRangeProvider = StateProvider<HistoryRange>((ref) => HistoryRange.lastDays(7));

/// Sinyal reload daftar penjualan — dinaikkan saat tab Penjualan dibuka agar
/// data terbaru (termasuk yang baru di-sync) langsung dimuat ulang.
final historyRefreshProvider = StateProvider<int>((ref) => 0);

/// Ringkasan omzet pada rentang aktif.
final historySummaryProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final range = ref.watch(historyRangeProvider);
  final api = ref.watch(apiClientProvider);
  return api.get('/reports/sales', query: {
    'from': range.from.toUtc().toIso8601String(),
    'to': range.to.toUtc().toIso8601String(),
  });
});

class TransactionHistoryScreen extends ConsumerStatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  ConsumerState<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends ConsumerState<TransactionHistoryScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  // Filter mode: 'semua' | 'selesai' | 'void' | 'qris' | 'tunai'.
  String _filter = 'semua';
  bool _loading = false;
  List<Map<String, dynamic>> _orders = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final range = ref.read(historyRangeProvider);
      final api = ref.read(apiClientProvider);
      final res = await api.get('/orders', query: {
        'from': range.from.toUtc().toIso8601String(),
        'to': range.to.toUtc().toIso8601String(),
        if (_filter == 'selesai') 'status': 2,
        if (_filter == 'void') 'status': 9,
        if (_filter == 'qris') 'payment': 'qris',
        if (_filter == 'tunai') 'payment': 'tunai',
        if (_query.isNotEmpty) 'q': _query,
        'limit': 100,
      });
      if (!mounted) return;
      setState(() {
        _orders = (res['data'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Ambil detail order lalu buka pratinjau cetak thermal.
  Future<void> _printOrder(Map<String, dynamic> order) async {
    final orderId = order['order_id'] as int;
    try {
      final api = ref.read(apiClientProvider);
      final detail = await api.get('/orders/$orderId');
      if (!mounted) return;

      final items = (detail['details'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .where((d) => (d['is_void'] as num?)?.toInt() != 1)
          .toList();

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PrintPreviewScreen(
            orderNo: (detail['order_no'] as String?) ?? (order['order_no'] as String?) ?? '-',
            items: items,
            total: (detail['total'] as num?)?.toDouble() ?? 0,
            queueNumber: detail['queue_number']?.toString(),
            outletName: (detail['nama_outlet'] as String?) ??
                (order['nama_outlet'] as String?) ??
                'SNDQ',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat struk: $e')),
      );
    }
  }

  Future<void> _pickRange() async {
    final current = ref.read(historyRangeProvider);

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.cloudWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Pilih Rentang Tanggal',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.midnight),
              ),
              const SizedBox(height: 2),
              const Text(
                'Filter riwayat transaksi & rekap omzet akurat',
                style: TextStyle(fontSize: 11.5, color: AppColors.slate),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in const ['Hari ini', 'Kemarin', '7 Hari', '30 Hari'])
                    ActionChip(
                      label: Text(preset),
                      onPressed: () => Navigator.pop(context, preset),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.calendar_month, size: 15),
                    label: const Text('Kustom'),
                    onPressed: () => Navigator.pop(context, 'custom'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.date_range, size: 16, color: AppColors.slate),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_dateFormat.format(current.from)} – ${_dateFormat.format(current.to)}',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (choice == null) return;

    HistoryRange? next;
    switch (choice) {
      case 'Hari ini':
        next = HistoryRange.today();
      case 'Kemarin':
        next = HistoryRange.yesterday();
      case '7 Hari':
        next = HistoryRange.lastDays(7);
      case '30 Hari':
        next = HistoryRange.lastDays(30);
      case 'custom':
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2024),
          lastDate: DateTime.now(),
          initialDateRange: DateTimeRange(start: current.from, end: current.to),
        );
        if (picked != null) next = HistoryRange.custom(picked.start, picked.end);
    }

    if (next != null) {
      ref.read(historyRangeProvider.notifier).state = next;
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final range = ref.watch(historyRangeProvider);
    final summary = ref.watch(historySummaryProvider);
    ref.listen<int>(historyRefreshProvider, (_, __) => _load());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Penjualan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(historySummaryProvider);
          await _load();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Ringkasan
            summary.when(
              loading: () => const SizedBox(height: 80, child: Center(child: CircularProgressIndicator())),
              error: (_, __) => const SizedBox.shrink(),
              data: (data) {
                final s = (data['summary'] as Map<String, dynamic>?) ?? const {};
                final total = (s['order_count'] as num?)?.toInt() ?? 0;
                final gross = (s['gross_sales'] as num?)?.toDouble() ?? 0;
                final qrisTotal = (s['qris_total'] as num?)?.toDouble() ?? 0;
                final qrisCount = (s['qris_count'] as num?)?.toInt() ?? 0;
                final cashTotal = (s['cash_total'] as num?)?.toDouble() ?? 0;
                final cashCount = (s['cash_count'] as num?)?.toInt() ?? 0;
                return Column(
                  children: [
                    Row(
                      children: [
                        _SummaryCard(
                          label: 'Total Omzet',
                          value: _currency.format(gross),
                          hint: '$total transaksi',
                          icon: Icons.payments_outlined,
                        ),
                        const SizedBox(width: 8),
                        _SummaryCard(
                          label: 'Rata-rata',
                          value: _currency.format(total == 0 ? 0 : gross / total),
                          hint: 'per transaksi',
                          icon: Icons.trending_up,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _SummaryCard(
                          label: 'QRIS',
                          value: _currency.format(qrisTotal),
                          hint: '$qrisCount transaksi',
                          icon: Icons.qr_code_2,
                        ),
                        const SizedBox(width: 8),
                        _SummaryCard(
                          label: 'Tunai',
                          value: _currency.format(cashTotal),
                          hint: '$cashCount transaksi',
                          icon: Icons.account_balance_wallet_outlined,
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),

            // Rentang tanggal
            OutlinedButton.icon(
              onPressed: _pickRange,
              icon: const Icon(Icons.date_range, size: 17),
              label: Text(range.label, style: const TextStyle(fontSize: 12)),
            ),
            const SizedBox(height: 10),

            // Pencarian
            TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Cari no. order atau nama pelanggan…',
                prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.slate),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                          _load();
                        },
                      ),
              ),
            ),
            const SizedBox(height: 10),

            // Filter status & metode pembayaran
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final entry in const [
                    ('semua', 'Semua'),
                    ('selesai', 'Selesai'),
                    ('void', 'Void'),
                    ('qris', 'QRIS'),
                    ('tunai', 'Tunai'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: _filter == entry.$1,
                        showCheckmark: false,
                        onSelected: (_) {
                          setState(() => _filter = entry.$1);
                          _load();
                        },
                        labelStyle: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _filter == entry.$1 ? AppColors.cloudWhite : AppColors.slate,
                        ),
                        selectedColor: AppColors.midnight,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.border),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_error!, style: const TextStyle(fontSize: 12, color: AppColors.error)),
              )
            else if (_orders.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'Tidak ada transaksi pada rentang ini. Coba ubah rentang tanggal atau tekan "Muat ulang".',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.slate),
                  ),
                ),
              )
            else ...[
              Text(
                'Menampilkan ${_orders.length} transaksi',
                style: const TextStyle(fontSize: 11, color: AppColors.slate),
              ),
              const SizedBox(height: 8),
              for (final order in _orders)
                _OrderCard(
                  order: order,
                  onPrint: () => _printOrder(order),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ReceiptDetailScreen(orderId: order['order_id'] as int),
                      ),
                    );
                    ref.invalidate(historySummaryProvider);
                    await _load();
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.hint,
    required this.icon,
  });

  final String label;
  final String value;
  final String hint;
  final IconData icon;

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
            Text(
              label,
              style: TextStyle(
                color: AppColors.cloudWhite.withValues(alpha: 0.7),
                fontSize: 10,
              ),
            ),
            Text(
              hint,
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

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap, required this.onPrint});

  final Map<String, dynamic> order;
  final VoidCallback onTap;
  final VoidCallback onPrint;

  @override
  Widget build(BuildContext context) {
    final status = (order['status'] as num?)?.toInt() ?? 0;
    final isVoid = status == 9;
    final total = (order['total'] as num?)?.toDouble() ?? 0;
    final createdAt = DateTime.tryParse(order['tgl_order']?.toString() ?? '')?.toLocal();
    final syncStatus = (order['sync_status'] as num?)?.toInt() ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      (order['order_no'] as String?) ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.midnight,
                      ),
                    ),
                  ),
                  if (isVoid)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'VOID',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    )
                  else
                    Text(
                      _currency.format(total),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.midnight,
                        decoration: isVoid ? TextDecoration.lineThrough : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.schedule, size: 11, color: AppColors.slate),
                  const SizedBox(width: 3),
                  Text(
                    createdAt == null ? '-' : _timeFormat.format(createdAt),
                    style: const TextStyle(fontSize: 10, color: AppColors.slate),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.payments_outlined, size: 11, color: AppColors.slate),
                  const SizedBox(width: 3),
                  Text(
                    (order['pembayaran_via'] as String?) ?? '-',
                    style: const TextStyle(fontSize: 10, color: AppColors.slate),
                  ),
                  if (order['cashier_name'] != null) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.person_outline, size: 11, color: AppColors.slate),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        order['cashier_name'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10, color: AppColors.slate),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: syncStatus == 1 ? AppColors.mint : AppColors.amber,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      syncStatus == 1 ? 'Tersinkron' : 'Menunggu sync',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: syncStatus == 1 ? Colors.white : AppColors.midnight,
                      ),
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: onPrint,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.print_outlined, size: 13, color: AppColors.mintDark),
                          const SizedBox(width: 3),
                          Text(
                            'Cetak',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.mintDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Detail',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.mintDark,
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 15, color: AppColors.mintDark),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
