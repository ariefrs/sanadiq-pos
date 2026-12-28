import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

/// Ubah path relatif dari server menjadi URL absolut.
String _absoluteUrl(String path) {
  if (path.startsWith('http')) return path;
  final base = Uri.parse(AppConfig.apiBaseUrl);
  return '${base.origin}$path';
}

/// Ringkasan angka untuk stat strip: total SKU, kategori, stok kritis.
class CatalogStats {
  const CatalogStats({required this.totalSku, required this.categories, required this.critical});

  final int totalSku;
  final int categories;
  final int critical;
}

class ProductItem {
  const ProductItem({
    required this.id,
    required this.sku,
    required this.namaProduct,
    required this.categoryId,
    required this.categoryName,
    required this.satuan,
    required this.foto,
    required this.harga,
    required this.varian,
    required this.stok,
    required this.minStok,
    required this.isActive,
  });

  final int id;
  final String? sku;
  final String namaProduct;
  final int? categoryId;
  final String? categoryName;
  final String satuan;
  final String? foto;
  final double harga;
  final String? varian;
  final double stok;
  final double minStok;
  final bool isActive;

  factory ProductItem.fromJson(Map<String, dynamic> j) => ProductItem(
        id: j['id'] as int,
        sku: j['sku'] as String?,
        namaProduct: j['nama_product'] as String,
        categoryId: j['category_id'] as int?,
        categoryName: j['category_name'] as String?,
        satuan: (j['satuan'] as String?) ?? 'Pcs',
        foto: j['foto'] as String?,
        harga: (j['harga'] as num?)?.toDouble() ?? 0,
        varian: j['varian'] as String?,
        stok: (j['stok_saat_ini'] as num?)?.toDouble() ?? 0,
        minStok: (j['min_stok'] as num?)?.toDouble() ?? 0,
        isActive: (j['is_active'] as int? ?? 1) == 1,
      );
}

class CategoryItem {
  const CategoryItem({required this.id, required this.name, required this.type});

  final int id;
  final String name;
  final String type;

  factory CategoryItem.fromJson(Map<String, dynamic> j) => CategoryItem(
        id: j['id'] as int,
        name: j['category_name'] as String,
        type: (j['category_type'] as String?) ?? 'product',
      );
}

/// Katalog produk milik merchant (termasuk yang nonaktif) dari server.
final productCatalogProvider =
    FutureProvider.autoDispose<List<ProductItem>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/products', query: {'include_inactive': true, 'limit': 200});
  return (res['data'] as List<dynamic>? ?? const [])
      .cast<Map<String, dynamic>>()
      .map(ProductItem.fromJson)
      .toList();
});

final categoriesProvider =
    FutureProvider.autoDispose<List<CategoryItem>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/categories', query: {'type': 'product'});
  return (res['data'] as List<dynamic>? ?? const [])
      .cast<Map<String, dynamic>>()
      .map(CategoryItem.fromJson)
      .toList();
});

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String _query = '';
  int? _categoryId;

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productCatalogProvider);
    final categories = ref.watch(categoriesProvider);
    final stockMgmt = ref.watch(hasFeatureProvider('INVENTORY_MGMT'));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog & Menu Produk'),
        actions: [
          IconButton(
            tooltip: 'Kelola kategori',
            onPressed: () => _openCategoryManager(categories.valueOrNull ?? const []),
            icon: const Icon(Icons.category_outlined),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              ref.invalidate(productCatalogProvider);
              ref.invalidate(categoriesProvider);
              ref.read(syncServiceProvider).pullCatalog().catchError((_) {});
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: products.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => _Empty(
          icon: Icons.cloud_off,
          title: 'Gagal memuat katalog',
          subtitle: '$e',
          onRetry: () {
            ref.invalidate(productCatalogProvider);
            ref.invalidate(categoriesProvider);
          },
        ),
        data: (list) {
          final cats = categories.valueOrNull ?? const <CategoryItem>[];
          final filtered = list.where((p) {
            final matchQuery = _query.trim().isEmpty ||
                p.namaProduct.toLowerCase().contains(_query.trim().toLowerCase()) ||
                (p.sku?.toLowerCase().contains(_query.trim().toLowerCase()) ?? false);
            final matchCat = _categoryId == null || p.categoryId == _categoryId;
            return matchQuery && matchCat;
          }).toList();

          final stats = _computeStats(list, cats);

          return Column(
            children: [
              _StatsStrip(stats: stats),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: 'Cari nama, SKU...',
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: () => _openProductForm(context, null, cats),
                      icon: const Icon(Icons.add),
                      label: const Text('Baru'),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  children: [
                    _FilterChip(
                      label: 'Semua (${list.length})',
                      selected: _categoryId == null,
                      onTap: () => setState(() => _categoryId = null),
                    ),
                    for (final c in cats)
                      _FilterChip(
                        label: '${c.name} (${list.where((p) => p.categoryId == c.id).length})',
                        selected: _categoryId == c.id,
                        onTap: () => setState(() => _categoryId = c.id),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? _Empty(
                        icon: Icons.inventory_2_outlined,
                        title: _query.isEmpty && _categoryId == null
                            ? 'Belum ada produk'
                            : 'Tidak ada hasil',
                        subtitle: _query.isEmpty && _categoryId == null
                            ? 'Tekan "Baru" untuk menambahkan produk pertama.'
                            : 'Coba ubah kata kunci atau filter kategori.',
                        onAction: _query.isEmpty && _categoryId == null
                            ? () => _openProductForm(context, null, cats)
                            : null,
                        actionLabel: 'Tambah Produk',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final p = filtered[index];
                          return _ProductCard(
                            product: p,
                            onEdit: () => _openProductForm(context, p, cats),
                            onDelete: () => _confirmDeactivate(p),
                            onToggle: () => _toggleActive(p),
                            onStockIn: stockMgmt ? () => _openStockIn(p) : null,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  CatalogStats _computeStats(List<ProductItem> list, List<CategoryItem> cats) {
    final critical = list
        .where((p) => p.isActive && p.minStok > 0 && p.stok <= p.minStok)
        .length;
    return CatalogStats(
      totalSku: list.length,
      categories: cats.length,
      critical: critical,
    );
  }

  Future<void> _toggleActive(ProductItem p) async {
    final api = ref.read(apiClientProvider);
    try {
      await api.patch('/products/${p.id}', data: {'is_active': p.isActive ? 0 : 1});
      if (!mounted) return;
      ref.invalidate(productCatalogProvider);
      // Segarkan cache lokal agar layar kasir ikut ter-update.
      ref.read(syncServiceProvider).pullCatalog().catchError((_) {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Future<void> _confirmDeactivate(ProductItem p) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nonaktifkan produk?'),
        content: Text(
          '"${p.namaProduct}" akan disembunyikan dari layar kasir, tetapi riwayat '
          'transaksi tetap tersimpan.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final api = ref.read(apiClientProvider);
    try {
      await api.delete('/products/${p.id}');
      if (!mounted) return;
      ref.invalidate(productCatalogProvider);
      ref.read(syncServiceProvider).pullCatalog().catchError((_) {});
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('"${p.namaProduct}" dinonaktifkan.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  void _openCategoryManager(List<CategoryItem> cats) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _CategoryManagerSheet(categories: cats),
    ).then((_) {
      ref.invalidate(categoriesProvider);
      ref.invalidate(productCatalogProvider);
    });
  }

  Future<void> _openProductForm(BuildContext context, ProductItem? existing, List<CategoryItem> cats) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => _ProductFormDialog(product: existing, categories: cats),
    );
    if (saved == true) {
      ref.invalidate(productCatalogProvider);
      ref.read(syncServiceProvider).pullCatalog().catchError((_) {});
    }
  }

  /// Tambah stok masuk (pembelian/opname) — hanya tampil saat INVENTORY_MGMT aktif.
  Future<void> _openStockIn(ProductItem p) async {
    final result = await showDialog<({double qty, String source})>(
      context: context,
      builder: (ctx) => _StockInDialog(product: p),
    );
    if (result == null || !mounted) return;

    final api = ref.read(apiClientProvider);
    try {
      await api.post('/products/${p.id}/stock-in', data: {
        'qty': result.qty,
        'source': result.source,
      });
      if (!mounted) return;
      ref.invalidate(productCatalogProvider);
      ref.read(syncServiceProvider).pullCatalog().catchError((_) {});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stok "${p.namaProduct}" bertambah ${result.qty.toStringAsFixed(0)}.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }
}

class _StockInDialog extends StatefulWidget {
  const _StockInDialog({required this.product});

  final ProductItem product;

  @override
  State<_StockInDialog> createState() => _StockInDialogState();
}

class _StockInDialogState extends State<_StockInDialog> {
  final _qtyController = TextEditingController();
  String _source = 'purchase';

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.product.stok;

    return AlertDialog(
      title: Text('Tambah Stok: ${widget.product.namaProduct}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Stok saat ini: ${current.toStringAsFixed(0)} ${widget.product.satuan}',
            style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _qtyController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Jumlah masuk',
              hintText: 'Mis. 10',
              prefixIcon: Icon(Icons.add_box_outlined, size: 18),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _source,
            decoration: const InputDecoration(labelText: 'Jenis mutasi'),
            items: const [
              DropdownMenuItem(value: 'purchase', child: Text('Pembelian')),
              DropdownMenuItem(value: 'opname', child: Text('Stok Opname')),
            ],
            onChanged: (v) => setState(() => _source = v ?? 'purchase'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(
          onPressed: () {
            final qty = double.tryParse(_qtyController.text.trim().replaceAll(',', '.'));
            if (qty == null || qty <= 0) return;
            Navigator.pop(context, (qty: qty, source: _source));
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.stats});

  final CatalogStats stats;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              label: 'Total Item',
              value: '${stats.totalSku} SKU',
              icon: Icons.inventory_2_outlined,
              color: AppColors.tertiary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatCard(
              label: 'Kategori',
              value: '${stats.categories} Aktif',
              icon: Icons.category_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatCard(
              label: 'Stok Krisis',
              value: '${stats.critical} Item',
              icon: Icons.warning_amber_rounded,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? AppColors.inverseSurface : AppColors.surfaceContainerLowest,
        shape: StadiumBorder(
          side: selected
              ? BorderSide.none
              : const BorderSide(color: AppColors.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.inverseOnSurface : AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
    this.onStockIn,
  });

  final ProductItem product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggle;
  final VoidCallback? onStockIn;

  @override
  Widget build(BuildContext context) {
    final lowStock = product.isActive && product.minStok > 0 && product.stok <= product.minStok;
    final outOfStock = product.stok <= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: product.foto != null && product.foto!.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      _absoluteUrl(product.foto!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.image_outlined, color: AppColors.outline),
                    ),
                  )
                : const Icon(Icons.image_outlined, color: AppColors.outline, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.namaProduct,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Switch(
                      value: product.isActive,
                      onChanged: (_) => onToggle(),
                      activeThumbColor: AppColors.onPrimaryContainer,
                      activeTrackColor: AppColors.primaryContainer,
                    ),
                  ],
                ),
                Text(
                  [
                    product.categoryName ?? 'Tanpa kategori',
                    if (product.sku != null) 'SKU: ${product.sku}',
                  ].join(' • '),
                  style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _currency.format(product.harga),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onSurface,
                            ),
                          ),
                          if (product.varian != null && product.varian!.isNotEmpty)
                            Text(
                              'Varian: ${product.varian}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Stok badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: outOfStock
                            ? AppColors.errorContainer
                            : lowStock
                                ? AppColors.tertiaryContainer
                                : AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        outOfStock
                            ? 'Habis'
                            : lowStock
                                ? 'Sisa ${product.stok.toStringAsFixed(0)}'
                                : '${product.stok.toStringAsFixed(0)} ${product.satuan}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: outOfStock
                              ? AppColors.onErrorContainer
                              : lowStock
                                  ? AppColors.onTertiaryContainer
                                  : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (onStockIn != null) ...[
                      _MiniAction(
                        icon: Icons.add_box_outlined,
                        label: 'Tambah Stok',
                        color: AppColors.success,
                        onTap: onStockIn!,
                      ),
                      const SizedBox(width: 8),
                    ],
                    _MiniAction(
                      icon: Icons.edit_outlined,
                      label: 'Edit',
                      color: AppColors.secondary,
                      onTap: onEdit,
                    ),
                    const SizedBox(width: 8),
                    _MiniAction(
                      icon: Icons.delete_outline,
                      label: 'Nonaktif',
                      color: AppColors.error,
                      onTap: onDelete,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
    this.onAction,
    this.actionLabel,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;
  final VoidCallback? onAction;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.outline),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.onSurface),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
            ),
            if (onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionLabel ?? 'Tambah'),
              ),
            ] else if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryManagerSheet extends ConsumerStatefulWidget {
  const _CategoryManagerSheet({required this.categories});

  final List<CategoryItem> categories;

  @override
  ConsumerState<_CategoryManagerSheet> createState() => _CategoryManagerSheetState();
}

class _CategoryManagerSheetState extends ConsumerState<_CategoryManagerSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    final api = ref.read(apiClientProvider);
    try {
      await api.post('/categories', data: {'category_name': name, 'category_type': 'product'});
      _controller.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Kategori "$name" ditambahkan.')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Future<void> _remove(CategoryItem c) async {
    final api = ref.read(apiClientProvider);
    try {
      await api.delete('/categories/${c.id}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Kategori "${c.name}" dihapus.')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Kelola Kategori',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.onSurface),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(hintText: 'Nama kategori baru'),
                    onSubmitted: (_) => _add(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add), label: const Text('Tambah')),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: widget.categories.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'Belum ada kategori.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.onSurfaceVariant),
                      ),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        for (final c in widget.categories)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.category_outlined, color: AppColors.primary),
                            title: Text(c.name),
                            trailing: IconButton(
                              tooltip: 'Hapus',
                              onPressed: () => _remove(c),
                              icon: const Icon(Icons.delete_outline, color: AppColors.error),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductFormDialog extends ConsumerStatefulWidget {
  const _ProductFormDialog({required this.product, required this.categories});

  final ProductItem? product;
  final List<CategoryItem> categories;

  @override
  ConsumerState<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends ConsumerState<_ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _minStock;
  late final TextEditingController _satuan;
  late final TextEditingController _varian;
  int? _categoryId;
  bool _saving = false;
  File? _photoFile;
  String? _fotoUrl;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.namaProduct ?? '');
    _price = TextEditingController(
      text: p == null ? '' : p.harga.toStringAsFixed(0),
    );
    _stock = TextEditingController(
      text: p == null ? '0' : p.stok.toStringAsFixed(0),
    );
    _minStock = TextEditingController(
      text: p == null ? '0' : p.minStok.toStringAsFixed(0),
    );
    _satuan = TextEditingController(text: p?.satuan ?? 'Pcs');
    _varian = TextEditingController(text: p?.varian ?? '');
    _categoryId = p?.categoryId;
    _fotoUrl = p?.foto;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    _minStock.dispose();
    _satuan.dispose();
    _varian.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      // maxWidth: 500 → lebar dibatasi 500px, tinggi mengikuti proporsi.
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 500,
        imageQuality: 82,
      );
      if (picked == null) return;
      setState(() => _photoFile = File(picked.path));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memilih foto: $e')));
    }
  }

  /// Unggah foto produk (multipart) ke endpoint produk yang sudah tersimpan.
  Future<void> _uploadPhoto(int productId, File file) async {
    final api = ref.read(apiClientProvider);
    final form = FormData.fromMap({
      'foto': await MultipartFile.fromFile(file.path, filename: file.uri.pathSegments.last),
    });
    try {
      // Jangan set contentType manual: untuk `FormData`, Dio 5 otomatis
      // mengisi `multipart/form-data; boundary=...`. Override tanpa boundary
      // membuat CI4 gagal mem-parse file (`getFile('foto')` -> null).
      await api.raw.post<Map<String, dynamic>>(
        '/products/$productId/photo',
        data: form,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final data = {
      'nama_product': _name.text.trim(),
      'harga': double.parse(_price.text.trim()),
      'satuan': _satuan.text.trim().isEmpty ? 'Pcs' : _satuan.text.trim(),
      'stok_saat_ini': double.parse(_stock.text.trim()),
      'min_stok': double.parse(_minStock.text.trim()),
      'category_id': _categoryId,
      'varian': _varian.text.trim().isEmpty ? null : _varian.text.trim(),
    };

    final api = ref.read(apiClientProvider);
    try {
      int? productId = widget.product?.id;
      if (_isEdit) {
        await api.patch('/products/${widget.product!.id}', data: data);
        productId = widget.product!.id;
      } else {
        final res = await api.post('/products', data: data);
        final created = res['data'];
        if (created is Map<String, dynamic>) productId = created['id'] as int?;
      }

      // Unggah foto bila pengguna memilih berkas baru (produk sudah bersid).
      final photo = _photoFile;
      if (photo != null && productId != null) {
        await _uploadPhoto(productId, photo);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 72,
                      height: 72,
                      color: AppColors.surfaceContainer,
                      child: _photoFile != null
                          ? Image.file(_photoFile!, fit: BoxFit.cover)
                          : (_fotoUrl != null && _fotoUrl!.isNotEmpty)
                              ? Image.network(
                                  _absoluteUrl(_fotoUrl!),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.image_outlined, color: AppColors.outline),
                                )
                              : const Icon(Icons.image_outlined, color: AppColors.outline),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Foto produk',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        const Text(
                          'Maks. lebar 500px, dikompres otomatis.',
                          style: TextStyle(fontSize: 10, color: AppColors.slate),
                        ),
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          onPressed: _saving ? null : _pickPhoto,
                          icon: const Icon(Icons.photo_camera_outlined, size: 16),
                          label: Text(
                            _photoFile != null ? 'Ganti foto' : 'Pilih foto',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nama produk'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _price,
                decoration: const InputDecoration(labelText: 'Harga jual (Rp)', prefixText: 'Rp '),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  if (n == null || n < 0) return 'Harga tidak valid';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int?>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Tanpa kategori'),
                  ),
                  for (final c in widget.categories)
                    DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stock,
                      decoration: const InputDecoration(labelText: 'Stok saat ini'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = double.tryParse(v?.trim() ?? '');
                        if (n == null || n < 0) return 'Tidak valid';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _minStock,
                      decoration: const InputDecoration(labelText: 'Stok minimum'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = double.tryParse(v?.trim() ?? '');
                        if (n == null || n < 0) return 'Tidak valid';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _satuan,
                      decoration: const InputDecoration(labelText: 'Satuan'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _varian,
                      decoration: const InputDecoration(labelText: 'Varian (opsional)'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isEdit ? 'Simpan' : 'Tambah'),
        ),
      ],
    );
  }
}
