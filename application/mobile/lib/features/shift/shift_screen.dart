import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

final closingsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/reports/closings');
  return (res['data'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
});

class ShiftScreen extends ConsumerStatefulWidget {
  const ShiftScreen({super.key});

  @override
  ConsumerState<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends ConsumerState<ShiftScreen> {
  bool _busy = false;

  Future<void> _openShift() async {
    final cashController = TextEditingController(text: '100000');
    var selectedShift = 1;
    final shift = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Buka Shift'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: cashController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Modal awal laci (Rp)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: selectedShift,
                decoration: const InputDecoration(labelText: 'Shift'),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Shift 1')),
                  DropdownMenuItem(value: 2, child: Text('Shift 2')),
                  DropdownMenuItem(value: 3, child: Text('Full Day')),
                ],
                onChanged: (v) => setDialogState(() => selectedShift = v ?? 1),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            FilledButton(
              onPressed: () => Navigator.pop(context, selectedShift),
              child: const Text('Buka'),
            ),
          ],
        ),
      ),
    );
    if (shift == null) return;

    setState(() => _busy = true);
    try {
      final api = ref.read(apiClientProvider);
      final outlets = await api.get('/outlets');
      final list = (outlets['data'] as List<dynamic>? ?? const []);
      if (list.isEmpty) throw ApiException(statusCode: 400, code: 'NO_OUTLET', message: 'Outlet belum tersedia.');

      final outletId = (list.first as Map<String, dynamic>)['id'] as int;
      await api.post('/reports/closings/open', data: {
        'outlet_id': outletId,
        'opening_cash': double.tryParse(cashController.text) ?? 0,
        'shift_number': shift,
      });
      ref.invalidate(closingsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Shift dibuka.')));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _closeShift(Map<String, dynamic> shift) async {
    final cashController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tutup Shift'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Modal awal: ${_currency.format(shift['opening_cash'] ?? 0)}'),
            const SizedBox(height: 12),
            TextField(
              controller: cashController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Uang fisik di laci (Rp)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Tutup Shift')),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.post('/reports/closings/${shift['id']}/close', data: {
        'actual_cash_on_hand': double.tryParse(cashController.text) ?? 0,
      });
      ref.invalidate(closingsProvider);
      if (mounted) {
        final discrepancy = (res['discrepancy'] as num?)?.toDouble() ?? 0;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              discrepancy == 0
                  ? 'Shift ditutup. Kas sesuai.'
                  : 'Shift ditutup. Selisih ${_currency.format(discrepancy)}.',
            ),
          ),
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

  @override
  Widget build(BuildContext context) {
    final closings = ref.watch(closingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shift Kasir'),
        actions: [
          IconButton(
            onPressed: _busy ? null : _openShift,
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Buka shift',
          ),
        ],
      ),
      body: closings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$e', textAlign: TextAlign.center),
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('Belum ada shift. Buka shift untuk mulai.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final shift = list[index];
              final isOpen = (shift['is_closing'] as int? ?? 0) == 0;
              final discrepancy = (shift['discrepancy'] as num?)?.toDouble() ?? 0;

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              (shift['closing_no'] as String?) ?? '-',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isOpen ? AppColors.mint : AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isOpen ? 'Terbuka' : 'Ditutup',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: isOpen ? AppColors.onAccent : AppColors.slate,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${shift['cashier_name']} · ${shift['nama_outlet']}',
                        style: const TextStyle(fontSize: 12, color: AppColors.slate),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _Metric(label: 'Modal', value: _currency.format(shift['opening_cash'] ?? 0)),
                          _Metric(label: 'Tunai', value: _currency.format(shift['total_sales_cash'] ?? 0)),
                          _Metric(
                            label: 'Non-tunai',
                            value: _currency.format(shift['total_sales_non_cash'] ?? 0),
                          ),
                        ],
                      ),
                      if (!isOpen) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Selisih: ${_currency.format(discrepancy)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: discrepancy == 0 ? AppColors.mintDark : AppColors.error,
                          ),
                        ),
                      ],
                      if (isOpen) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _busy ? null : () => _closeShift(shift),
                            child: const Text('Tutup Shift & Rekonsiliasi'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: AppColors.slate)),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.midnight),
          ),
        ],
      ),
    );
  }
}
