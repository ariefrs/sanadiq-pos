import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/config/app_config.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_logo.dart';
import '../history/print_preview_screen.dart';
import '../tokens/token_badge.dart';
import 'cart_controller.dart';
import 'payment_screen.dart';

final _currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final _searchController = TextEditingController();
  final _customerController = TextEditingController();
  final _queueController = TextEditingController();
  String _query = '';
  int? _categoryId;
  bool _processing = false;

  @override
  void dispose() {
    _searchController.dispose();
    _customerController.dispose();
    _queueController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Tarik katalog terbaru dari server saat layar kasir dibuka, sehingga
    // produk yang baru dibuat di tab Produk langsung muncul (bug Warman/
    // GT8 Dot Net: kasir menampilkan "Belum ada produk" meski produk sudah
    // dibuat). Gagal (offline) dibiarkan senyap — katalog lokal tetap dipakai.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await ref.read(syncServiceProvider).pullCatalog();
      } catch (_) {
        // offline: pakai katalog lokal
      }
      if (mounted) {
        ref.invalidate(productsProvider);
        ref.invalidate(categoriesProvider);
      }
    });
  }

  Future<void> _checkout() async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty || _processing) return;

    final result = await Navigator.of(context).push<PaymentResult>(
      MaterialPageRoute<PaymentResult>(
        builder: (_) => PaymentScreen(total: cart.total, itemCount: cart.itemCount),
      ),
    );
    if (result == null) return;
    final method = result.method;

    setState(() => _processing = true);
    try {
      final store = ref.read(secureStoreProvider);
      final merchantCode = await store.merchantCode ?? '';
      final outletCode = await store.outletCode ?? '';
      final deviceCode = await store.deviceCode ?? 'D1';

      final numbers = await ref.read(orderNumberGeneratorProvider).next(
            merchantCode: merchantCode,
            outletCode: outletCode,
            deviceCode: deviceCode,
          );

      final db = ref.read(databaseProvider);
      await db.insertOrder(
        order: LocalOrdersCompanion.insert(
          clientUuid: numbers.clientUuid,
          orderNo: numbers.orderNo,
          outletCode: outletCode,
          deviceCode: deviceCode,
          tglOrder: DateTime.now(),
          subTotal: Value(cart.subTotal),
          discount: Value(cart.discount),
          discountPct: Value(cart.effectiveDiscountPct),
          total: Value(cart.total),
          pembayaranVia: Value(method),
          status: const Value(2),
          jumlahItem: Value(cart.itemCount),
          queueNumber: cart.queueNumber.trim().isEmpty
              ? const Value.absent()
              : Value(int.tryParse(cart.queueNumber.trim())),
          customerName: cart.customerName.trim().isEmpty
              ? const Value.absent()
              : Value(cart.customerName.trim()),
          syncStatus: const Value(0),
        ),
        details: cart.items
            .map(
              (item) => LocalOrderDetailsCompanion.insert(
                orderId: 0,
                productId: Value(item.productId),
                namaProduct: item.namaProduct,
                qty: Value(item.qty),
                harga: Value(item.harga),
                subTotal: Value(item.lineTotal),
                totalDetails: Value(item.lineTotal),
              ),
            )
            .toList(),
      );

      // Potong stok lokal agar daftar produk POS langsung mencerminkan sisa
      // stok (server menyusul lewat sync & pullCatalog berikutnya).
      final stockDeltas = <int, int>{};
      for (final item in cart.items) {
        if (item.productId > 0) {
          stockDeltas[item.productId] = (stockDeltas[item.productId] ?? 0) + item.qty;
        }
      }
      await db.decrementStock(stockDeltas);
      ref.invalidate(productsProvider);

      // Snapshot untuk dialog cetak — keranjang di-clear di bawah.
      final receiptItems = cart.items
          .map(
            (item) => <String, dynamic>{
              'qty': item.qty,
              'nama_product': item.namaProduct,
              'total_details': item.lineTotal,
            },
          )
          .toList();
      final receiptTotal = cart.total;
      final receiptCustomerName = cart.customerName.trim();
      final receiptQueueNumber = cart.queueNumber.trim();
      final receiptCashierName = (ref.read(authControllerProvider).user?['name'] as String?) ?? '';

      ref.read(cartProvider.notifier).clear();
      _customerController.clear();
      _queueController.clear();
      ref.invalidate(pendingSyncCountProvider);

      final syncResult = await ref.read(syncServiceProvider).syncNow();
      ref.invalidate(billingProvider);

      if (!mounted) return;
      final message = syncResult.success
          ? 'Transaksi ${numbers.orderNo} tersimpan & tersinkron.'
          : 'Transaksi ${numbers.orderNo} tersimpan offline. Akan disinkronkan otomatis.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

      // Tawarkan cetak struk setelah pembayaran (bug Reni/Pexita Kitchen).
      if (!mounted) return;
      await _offerReceiptPrint(
        orderNo: numbers.orderNo,
        items: receiptItems,
        total: receiptTotal,
        queueNumber: receiptQueueNumber.isEmpty ? null : receiptQueueNumber,
        customerName: receiptCustomerName.isEmpty ? null : receiptCustomerName,
        cashierName: receiptCashierName.isEmpty ? null : receiptCashierName,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan transaksi: $e')),
      );
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  /// Tawarkan cetak struk setelah pembayaran sukses (bug Reni/Pexita Kitchen).
  /// Item dan total diambil dari snapshot keranjang sebelum di-clear.
  Future<void> _offerReceiptPrint({
    required String orderNo,
    required List<Map<String, dynamic>> items,
    required double total,
    String? queueNumber,
    String? customerName,
    String? cashierName,
  }) async {
    final print = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cetak struk?'),
        content: Text('Transaksi $orderNo tersimpan. Cetak struk thermal sekarang?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Nanti')),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.print_outlined),
            label: const Text('Cetak'),
          ),
        ],
      ),
    );
    if (print != true || !mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PrintPreviewScreen(
          orderNo: orderNo,
          items: items,
          total: total,
          queueNumber: queueNumber,
          customerName: customerName,
          cashierName: cashierName,
        ),
      ),
    );
  }

  /// Dialog tambah item manual: nama produk + harga diketik kasir.
  /// Dipakai saat fitur Manajemen Produk belum aktif, atau untuk item
  /// yang tidak ada di katalog.
  Future<void> _addManualItem() async {
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final qtyController = TextEditingController(text: '1');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah Item Manual'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama produk'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama produk wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga jual',
                  prefixText: 'Rp ',
                ),
                validator: (v) {
                  final value = double.tryParse((v ?? '').replaceAll('.', ''));
                  if (value == null || value <= 0) return 'Harga harus lebih dari 0';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: qtyController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Qty'),
                validator: (v) {
                  final value = int.tryParse(v ?? '');
                  if (value == null || value < 1) return 'Qty minimal 1';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              // Validasi HARUS di dalam dialog: setelah pop, FormState sudah dibuang.
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Tambahkan'),
          ),
        ],
      ),
    );

    if (saved != true) return;

    final harga = double.tryParse(priceController.text.replaceAll('.', '')) ?? 0;
    final qty = int.tryParse(qtyController.text) ?? 1;

    ref.read(cartProvider.notifier).addManual(
          namaProduct: nameController.text,
          harga: harga,
          qty: qty,
        );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        // Halaman kasir tidak memakai AppBar, jadi header harus diberi jarak
        // dari status bar (baterai/sinyal) secara eksplisit.
        return SafeArea(
          bottom: false,
          child: Column(
            children: [
              const _PosHeader(),
              const BillingBanner(),
              Expanded(
                child: isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: _buildCatalog()),
                          const VerticalDivider(width: 1),
                          SizedBox(width: 360, child: _buildCart()),
                        ],
                      )
                    : _buildCatalog(),
              ),
              if (!isWide) _buildMobileCartBar(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCatalog() {
    final products = ref.watch(productsProvider((query: _query, categoryId: _categoryId)));
    final categories = ref.watch(categoriesProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Cari produk atau SKU…',
                    prefixIcon: const Icon(Icons.search, color: AppColors.slate),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close, color: AppColors.slate),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                width: 48,
                child: Material(
                  color: AppColors.midnight,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _addManualItem,
                    child: const Tooltip(
                      message: 'Tambah item manual',
                      child: Icon(Icons.playlist_add, color: AppColors.cloudWhite),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: categories.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (list) => ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _CategoryChip(
                  label: 'Semua',
                  selected: _categoryId == null,
                  onTap: () => setState(() => _categoryId = null),
                ),
                for (final c in list)
                  _CategoryChip(
                    label: c.name,
                    selected: _categoryId == c.id,
                    onTap: () => setState(() => _categoryId = c.id),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: products.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, __) => _EmptyState(
              icon: Icons.cloud_off,
              title: 'Katalog belum tersedia',
              subtitle: 'Tarik data saat online agar katalog bisa dipakai offline.\n$e',
            ),
            data: (list) {
              if (list.isEmpty) {
                final productsEnabled = ref.watch(hasFeatureProvider('PRODUCTS'));
                return _EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: productsEnabled ? 'Belum ada produk' : 'Katalog produk tidak aktif',
                  subtitle: productsEnabled
                      ? 'Belum ada produk. Buka tab "Produk" untuk menambahkan katalog, '
                          'lalu sinkronkan.'
                      : 'Fitur Manajemen Produk belum diaktifkan. Kasir tetap bisa mencatat '
                          'transaksi dengan mengetik nama produk dan harga secara manual.',
                  action: productsEnabled
                      ? null
                      : FilledButton.icon(
                          onPressed: _addManualItem,
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah Item Manual'),
                        ),
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.82,
                ),
                itemCount: list.length,
                itemBuilder: (context, index) {
                  final product = list[index];
                  return _ProductCard(
                    product: product,
                    onTap: () {
                      ref.read(cartProvider.notifier).addProduct(product);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            duration: const Duration(milliseconds: 700),
                            content: Text('${product.namaProduct} ditambahkan'),
                          ),
                        );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCart() {
    final cart = ref.watch(cartProvider);

    return Container(
      color: Colors.white,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.shopping_cart_outlined, color: AppColors.midnight),
                const SizedBox(width: 8),
                const Text(
                  'Keranjang',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.midnight),
                ),
                const Spacer(),
                if (!cart.isEmpty)
                  TextButton(
                    onPressed: () => ref.read(cartProvider.notifier).clear(),
                    child: const Text('Kosongkan', style: TextStyle(color: AppColors.error)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: cart.isEmpty
                ? const _EmptyState(
                    icon: Icons.touch_app_outlined,
                    title: 'Keranjang kosong',
                    subtitle: 'Ketuk produk untuk menambah pesanan.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: cart.items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) =>
                        _CartLine(item: cart.items[index]),
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Nama pelanggan & nomor antrean (opsional, tersimpan di order).
                TextField(
                  controller: _customerController,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (v) => ref.read(cartProvider.notifier).setCustomerName(v),
                  decoration: const InputDecoration(
                    labelText: 'Nama pelanggan (opsional)',
                    prefixIcon: Icon(Icons.person_outline, size: 18),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _queueController,
                  keyboardType: TextInputType.number,
                  onChanged: (v) => ref.read(cartProvider.notifier).setQueueNumber(v),
                  decoration: const InputDecoration(
                    labelText: 'Nomor antrean (opsional)',
                    prefixIcon: Icon(Icons.numbers, size: 18),
                  ),
                ),
                if (ref.watch(hasFeatureProvider('DISCOUNT_MODE'))) ...[
                  const SizedBox(height: 8),
                  const _DiscountInput(),
                ],
                const SizedBox(height: 12),
                _TotalRow(label: 'Subtotal', value: _currency.format(cart.subTotal)),
                if (cart.discount > 0)
                  _TotalRow(label: 'Diskon', value: '- ${_currency.format(cart.discount)}'),
                const SizedBox(height: 6),
                _TotalRow(
                  label: 'Total',
                  value: _currency.format(cart.total),
                  emphasize: true,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: cart.isEmpty || _processing ? null : _checkout,
                    icon: _processing
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.midnight),
                          )
                        : const Icon(Icons.point_of_sale),
                    label: Text(_processing ? 'Memproses…' : 'Bayar ${_currency.format(cart.total)}'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileCartBar() {
    final cart = ref.watch(cartProvider);
    if (cart.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: AppColors.midnight,
        boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _showCartSheet,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 20,
                        color: AppColors.cloudWhite.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${cart.itemCount} item • ubah',
                            style: TextStyle(
                              color: AppColors.cloudWhite.withValues(alpha: 0.7),
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            _currency.format(cart.total),
                            style: const TextStyle(
                              color: AppColors.cloudWhite,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: _processing ? null : _checkout,
              icon: const Icon(Icons.point_of_sale),
              label: const Text('Bayar'),
            ),
          ],
        ),
      ),
    );
  }

  /// Buka lembar keranjang agar kasir bisa meninjau, mengubah qty, atau
  /// menghapus item sebelum menyelesaikan pembayaran (bug: item yang dibatalkan
  /// pembeli tak bisa dihapus di layar ponsel).
  void _showCartSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _CartSheet(),
    );
  }
}

class _PosHeader extends ConsumerWidget {
  const _PosHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingSyncCountProvider);
    final auth = ref.watch(authControllerProvider);

    return Container(
      color: AppColors.midnight,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          BrandLogo.mark(size: 26, onDark: true),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (auth.merchant?['name'] as String?) ?? 'SNDQ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.cloudWhite,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Kasir: ${(auth.user?['name'] as String?) ?? '-'}',
                  style: TextStyle(
                    color: AppColors.cloudWhite.withValues(alpha: 0.65),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          pending.maybeWhen(
            data: (count) => Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: count > 0
                    ? AppColors.amber
                    : AppColors.cloudWhite.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    count > 0 ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined,
                    size: 14,
                    color: count > 0 ? AppColors.midnight : AppColors.cloudWhite,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: count > 0 ? AppColors.midnight : AppColors.cloudWhite,
                    ),
                  ),
                ],
              ),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          const TokenBadge(compact: true),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onTap});

  final LocalProduct product;
  final VoidCallback onTap;

  /// Ubah path relatif dari server (mis. `/sanadiq/api/v1/product-images/x.jpg`)
  /// menjadi URL absolut yang bisa dimuat `Image.network`.
  static String _absoluteUrl(String path) {
    if (path.startsWith('http')) return path;
    final base = Uri.parse(AppConfig.apiBaseUrl);
    return '${base.origin}$path';
  }

  @override
  Widget build(BuildContext context) {
    final lowStock = product.stok <= 5;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: product.foto != null && product.foto!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            _absoluteUrl(product.foto!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const _ProductPlaceholder(),
                          ),
                        )
                      : const _ProductPlaceholder(),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product.namaProduct,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.midnight,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _currency.format(product.harga),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: AppColors.midnight,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: lowStock ? AppColors.amber : AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Stok ${product.stok.toInt()}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: lowStock ? AppColors.midnight : AppColors.slate,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris keranjang dengan stepper qty dan tombol hapus eksplisit — dipakai di
/// panel keranjang (layar lebar) maupun di lembar keranjang layar ponsel.
class _CartLine extends ConsumerWidget {
  const _CartLine({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.namaProduct,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.midnight,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (item.isManual) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.cyan.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'manual',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.cyanDark,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _currency.format(item.lineTotal),
                  style: const TextStyle(fontSize: 12, color: AppColors.slate),
                ),
              ],
            ),
          ),
          _QtyStepper(
            qty: item.qty,
            onMinus: () => ref.read(cartProvider.notifier).decrement(item.key),
            onPlus: () => ref.read(cartProvider.notifier).increment(item.key),
          ),
          const SizedBox(width: 6),
          SizedBox(
            height: 32,
            width: 32,
            child: Material(
              color: AppColors.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => ref.read(cartProvider.notifier).remove(item.key),
                child: const Icon(Icons.delete_outline, size: 16, color: AppColors.error),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lembar bawah untuk meninjau & mengubah keranjang di layar ponsel.
class _CartSheet extends ConsumerStatefulWidget {
  const _CartSheet();

  @override
  ConsumerState<_CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends ConsumerState<_CartSheet> {
  late final TextEditingController _customerController;
  late final TextEditingController _queueController;

  @override
  void initState() {
    super.initState();
    final cart = ref.read(cartProvider);
    _customerController = TextEditingController(text: cart.customerName);
    _queueController = TextEditingController(text: cart.queueNumber);
  }

  @override
  void dispose() {
    _customerController.dispose();
    _queueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.shopping_cart_outlined, color: AppColors.midnight),
                  const SizedBox(width: 8),
                  const Text(
                    'Ubah Keranjang',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.midnight),
                  ),
                  const Spacer(),
                  if (!cart.isEmpty)
                    TextButton(
                      onPressed: () => ref.read(cartProvider.notifier).clear(),
                      child: const Text('Kosongkan', style: TextStyle(color: AppColors.error)),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: cart.isEmpty
                  ? const _EmptyState(
                      icon: Icons.touch_app_outlined,
                      title: 'Keranjang kosong',
                      subtitle: 'Ketuk produk untuk menambah pesanan.',
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: cart.items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, index) => _CartLine(item: cart.items[index]),
                    ),
            ),
            if (!cart.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Column(
                  children: [
                    TextField(
                      controller: _customerController,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (v) =>
                          ref.read(cartProvider.notifier).setCustomerName(v),
                      decoration: const InputDecoration(
                        labelText: 'Nama pelanggan (opsional)',
                        hintText: 'Mis. Bu Sari',
                        prefixIcon: Icon(Icons.person_outline, size: 18),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _queueController,
                      keyboardType: TextInputType.number,
                      onChanged: (v) =>
                          ref.read(cartProvider.notifier).setQueueNumber(v),
                      decoration: const InputDecoration(
                        labelText: 'Nomor antrean (opsional)',
                        hintText: 'Mis. 8',
                        prefixIcon: Icon(Icons.numbers, size: 18),
                      ),
                    ),
                    if (ref.watch(hasFeatureProvider('DISCOUNT_MODE'))) ...[
                      const SizedBox(height: 8),
                      const _DiscountInput(),
                    ],
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TotalRow(label: 'Total', value: _currency.format(cart.total), emphasize: true),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.check),
                    label: const Text('Selesai'),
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

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? AppColors.cloudWhite : AppColors.slate,
        ),
        selectedColor: AppColors.midnight,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.border),
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({required this.qty, required this.onMinus, required this.onPlus});

  final int qty;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(icon: Icons.remove, onTap: onMinus),
        SizedBox(
          width: 28,
          child: Text(
            '$qty',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.midnight),
          ),
        ),
        _StepButton(icon: Icons.add, onTap: onPlus),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      width: 32,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Icon(icon, size: 16, color: AppColors.midnight),
        ),
      ),
    );
  }
}

class _DiscountInput extends ConsumerStatefulWidget {
  const _DiscountInput();

  @override
  ConsumerState<_DiscountInput> createState() => _DiscountInputState();
}

class _DiscountInputState extends ConsumerState<_DiscountInput> {
  late final TextEditingController _pctController;
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    final cart = ref.read(cartProvider);
    _pctController = TextEditingController(
        text: cart.discountPct > 0 ? '${cart.discountPct}' : '');
    _amountController = TextEditingController(
        text: cart.discountAmount > 0 ? cart.discountAmount.toStringAsFixed(0) : '');
  }

  @override
  void dispose() {
    _pctController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _pctController,
          keyboardType: TextInputType.number,
          onChanged: (v) {
            final parsed = int.tryParse(v.trim());
            final pct = parsed == null ? 0 : (parsed < 0 ? 0 : (parsed > 100 ? 100 : parsed));
            if (_amountController.text.isNotEmpty) _amountController.clear();
            ref.read(cartProvider.notifier).setDiscount(pct);
          },
          decoration: const InputDecoration(
            labelText: 'Diskon (%)',
            hintText: '0',
            prefixIcon: Icon(Icons.percent, size: 18),
            suffixText: '%',
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: false),
          onChanged: (v) {
            final parsed = double.tryParse(v.trim().replaceAll(',', '.'));
            if (_pctController.text.isNotEmpty) _pctController.clear();
            ref.read(cartProvider.notifier).setDiscountAmount(parsed ?? 0);
          },
          decoration: const InputDecoration(
            labelText: 'Diskon (Rp) — nilai bulat',
            hintText: '0',
            prefixIcon: Icon(Icons.payments_outlined, size: 18),
          ),
        ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.value, this.emphasize = false});

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: emphasize ? 14 : 12,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w500,
              color: emphasize ? AppColors.midnight : AppColors.slate,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: emphasize ? 16 : 12,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
              color: AppColors.midnight,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.slate.withValues(alpha: 0.5)),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.midnight),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.slate, height: 1.4),
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Placeholder netral untuk produk tanpa foto — bukan ikon kopi,
/// karena merchant menjual berbagai jenis barang (bug dari pengguna).
class _ProductPlaceholder extends StatelessWidget {
  const _ProductPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(Icons.image_outlined, color: AppColors.slate, size: 32),
    );
  }
}
