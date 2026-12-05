import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/admin_models.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/admin_table.dart';
import '../../core/widgets/filter_chips.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_pill.dart';

/// Master paket top-up token (CRUD), sumber: tbl_topup_packages.
class PackagesScreen extends ConsumerStatefulWidget {
  const PackagesScreen({super.key});

  @override
  ConsumerState<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends ConsumerState<PackagesScreen> {
  String _filter = 'All Packages';

  static const _options = ['All Packages', 'Active', 'Inactive', 'Popular Highlighted'];

  @override
  Widget build(BuildContext context) {
    final packagesAsync = ref.watch(packagesProvider);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Token Top-Up Packages',
          description: 'Master paket token & harga yang tampil di aplikasi kasir.',
          action: FilledButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Create New Package'),
            onPressed: () => _openForm(),
          ),
        ),
        const SizedBox(height: 20),
        FilterChipRow(
          options: _options,
          selected: _filter,
          onSelected: (v) => setState(() => _filter = v),
        ),
        const SizedBox(height: 16),
        packagesAsync.when(
          data: (packages) {
            final filtered = switch (_filter) {
              'Active' => packages.where((p) => p.isActive).toList(),
              'Inactive' => packages.where((p) => !p.isActive).toList(),
              'Popular Highlighted' => packages.where((p) => p.isPopular).toList(),
              _ => packages,
            };
            return AdminTable(
              columns: const [
                DataColumn(label: Text('Order')),
                DataColumn(label: Text('Code & Name')),
                DataColumn(label: Text('Tokens')),
                DataColumn(label: Text('Pricing & Discount')),
                DataColumn(label: Text('Promo Badge')),
                DataColumn(label: Text('Popular')),
                DataColumn(label: Text('Active')),
                DataColumn(label: Text('Actions')),
              ],
              rows: [
                for (final p in filtered)
                  DataRow(
                    cells: [
                      DataCell(Text('${p.sortOrder}')),
                      DataCell(Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(p.code, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(p.name, style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                        ],
                      )),
                      DataCell(Text('${p.tokens}')),
                      DataCell(Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Rp ${_rp(p.price)}'),
                          if (p.discountPct > 0)
                            Text('-${p.discountPct}%', style: const TextStyle(fontSize: 11, color: AppColors.success)),
                        ],
                      )),
                      DataCell(p.badge == null || p.badge!.isEmpty
                          ? const Text('—')
                          : StatusPill(label: p.badge!, tone: 'info')),
                      DataCell(Icon(
                        p.isPopular ? Icons.star : Icons.star_border,
                        color: p.isPopular ? AppColors.warning : AppColors.outline,
                        size: 20,
                      )),
                      DataCell(StatusPill(
                        label: p.isActive ? 'Active' : 'Inactive',
                        tone: p.isActive ? 'success' : 'neutral',
                      )),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            tooltip: 'Edit',
                            onPressed: () => _openForm(package: p),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            tooltip: 'Hapus',
                            onPressed: () => _delete(p),
                          ),
                        ],
                      )),
                    ],
                  ),
              ],
            );
          },
          loading: () => const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator())),
          error: (e, _) => _ErrorBox(message: '$e'),
        ),
      ],
    );
  }

  void _openForm({TopupPackage? package}) {
    showDialog<void>(
      context: context,
      builder: (_) => _PackageFormDialog(package: package),
    );
  }

  Future<void> _delete(TopupPackage p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nonaktifkan paket?'),
        content: Text('"${p.name}" (${p.code}) akan dinonaktifkan (soft-delete). Invoice lama tetap valid.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Nonaktifkan')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(adminRepositoryProvider).deletePackage(p.id);
      ref.invalidate(packagesProvider);
    } catch (e) {
      if (mounted) _showSnack('Gagal: $e');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  static String _rp(String decimal) {
    final v = double.tryParse(decimal) ?? 0;
    final s = v.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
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

/// Form create/edit paket: klien hanya mengisi price_before + discount_pct;
/// tokens & price dihitung backend.
class _PackageFormDialog extends ConsumerStatefulWidget {
  const _PackageFormDialog({this.package});

  final TopupPackage? package;

  @override
  ConsumerState<_PackageFormDialog> createState() => _PackageFormDialogState();
}

class _PackageFormDialogState extends ConsumerState<_PackageFormDialog> {
  late final TextEditingController _code;
  late final TextEditingController _name;
  late final TextEditingController _priceBefore;
  late final TextEditingController _discountPct;
  late final TextEditingController _badge;
  late final TextEditingController _sortOrder;
  bool _popular = false;
  bool _active = true;
  bool _submitting = false;
  String? _error;

  bool get _isEdit => widget.package != null;

  @override
  void initState() {
    super.initState();
    final p = widget.package;
    _code = TextEditingController(text: p?.code ?? '');
    _name = TextEditingController(text: p?.name ?? '');
    _priceBefore = TextEditingController(text: p?.priceBefore ?? '');
    _discountPct = TextEditingController(text: '${p?.discountPct ?? 0}');
    _badge = TextEditingController(text: p?.badge ?? '');
    _sortOrder = TextEditingController(text: '${p?.sortOrder ?? 0}');
    _popular = p?.isPopular ?? false;
    _active = p?.isActive ?? true;
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _priceBefore.dispose();
    _discountPct.dispose();
    _badge.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim();
    final name = _name.text.trim();
    final priceBefore = double.tryParse(_priceBefore.text.trim());
    final discountPct = int.tryParse(_discountPct.text.trim()) ?? 0;
    final sortOrder = int.tryParse(_sortOrder.text.trim()) ?? 0;

    if (code.isEmpty || name.isEmpty) {
      setState(() => _error = 'Kode dan nama wajib diisi.');
      return;
    }
    if (priceBefore == null || priceBefore <= 0) {
      setState(() => _error = 'Harga dasar (price_before) wajib > 0.');
      return;
    }
    if (discountPct < 0 || discountPct > 100) {
      setState(() => _error = 'Diskon harus 0–100%.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final repo = ref.read(adminRepositoryProvider);
      if (_isEdit) {
        await repo.updatePackage(
          widget.package!.id,
          code: code,
          name: name,
          priceBefore: priceBefore,
          discountPct: discountPct,
          badge: _badge.text.trim().isEmpty ? null : _badge.text.trim(),
          isPopular: _popular,
          isActive: _active,
          sortOrder: sortOrder,
        );
      } else {
        await repo.createPackage(
          code: code,
          name: name,
          priceBefore: priceBefore,
          discountPct: discountPct,
          badge: _badge.text.trim().isEmpty ? null : _badge.text.trim(),
          isPopular: _popular,
          isActive: _active,
          sortOrder: sortOrder,
        );
      }
      ref.invalidate(packagesProvider);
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
      title: Text(_isEdit ? 'Edit Paket' : 'Buat Paket'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _field(_code, 'Kode (mis. STARTER)'),
              const SizedBox(height: 12),
              _field(_name, 'Nama paket'),
              const SizedBox(height: 12),
              _field(_priceBefore, 'Harga dasar / price_before (Rp)', number: true),
              const SizedBox(height: 12),
              _field(_discountPct, 'Diskon (%)', number: true),
              const SizedBox(height: 12),
              _field(_badge, 'Badge promo (opsional)'),
              const SizedBox(height: 12),
              _field(_sortOrder, 'Urutan tampil', number: true),
              const SizedBox(height: 4),
              Text(
                'tokens = price_before ÷ PRICE_PER_TOKEN;  price = price_before × (100−diskon)%',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: _popular,
                title: const Text('Tandai "Paling Populer"'),
                onChanged: (v) => setState(() => _popular = v ?? false),
                contentPadding: EdgeInsets.zero,
              ),
              CheckboxListTile(
                value: _active,
                title: const Text('Aktif'),
                onChanged: (v) => setState(() => _active = v ?? true),
                contentPadding: EdgeInsets.zero,
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
              ],
            ],
          ),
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
              : Text(_isEdit ? 'Simpan' : 'Buat'),
        ),
      ],
    );
  }

  Widget _field(TextEditingController c, String label, {bool number = false}) {
    return TextField(
      controller: c,
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
    );
  }
}