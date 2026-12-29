import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';

/// Satu baris keranjang.
///
/// `productId == 0` menandai item manual (nama & harga diketik kasir) —
/// dipakai saat fitur Manajemen Produk belum diaktifkan.
class CartItem {
  const CartItem({
    required this.productId,
    required this.namaProduct,
    required this.harga,
    this.qty = 1,
    this.isManual = false,
  });

  final int productId;
  final String namaProduct;
  final double harga;
  final int qty;
  final bool isManual;

  double get lineTotal => harga * qty;

  /// Kunci unik baris: produk memakai id, item manual memakai nama+harga.
  String get key => isManual ? 'manual:$namaProduct:$harga' : 'product:$productId';

  CartItem copyWith({int? qty}) => CartItem(
        productId: productId,
        namaProduct: namaProduct,
        harga: harga,
        qty: qty ?? this.qty,
        isManual: isManual,
      );

  factory CartItem.fromProduct(LocalProduct product) => CartItem(
        productId: product.id,
        namaProduct: product.namaProduct,
        harga: product.harga,
      );
}

class CartState {
  const CartState({
    this.items = const [],
    this.discountPct = 0,
    this.discountAmount = 0,
    this.customerName = '',
    this.queueNumber = '',
  });

  final List<CartItem> items;
  final int discountPct;
  final double discountAmount;
  final String customerName;
  final String queueNumber;

  double get subTotal => items.fold(0, (sum, i) => sum + i.lineTotal);

  /// Nilai potongan: prioritas ke input nominal; bila kosong, pakai persen.
  double get discount {
    final raw = discountAmount > 0 ? discountAmount : (subTotal * discountPct / 100);
    return raw.clamp(0.0, subTotal);
  }

  /// Persen efektif (turunan) agar kolom `discount_pct` tetap bermakna di
  /// laporan meski diskon dimasukkan sebagai nominal bulat.
  int get effectiveDiscountPct =>
      discount <= 0 || subTotal <= 0 ? 0 : ((discount / subTotal) * 100).round();

  double get total => subTotal - discount;
  int get itemCount => items.fold(0, (sum, i) => sum + i.qty);
  bool get isEmpty => items.isEmpty;

  CartState copyWith({
    List<CartItem>? items,
    int? discountPct,
    double? discountAmount,
    String? customerName,
    String? queueNumber,
  }) =>
      CartState(
        items: items ?? this.items,
        discountPct: discountPct ?? this.discountPct,
        discountAmount: discountAmount ?? this.discountAmount,
        customerName: customerName ?? this.customerName,
        queueNumber: queueNumber ?? this.queueNumber,
      );
}

class CartController extends StateNotifier<CartState> {
  CartController() : super(const CartState());

  void addProduct(LocalProduct product) => _add(CartItem.fromProduct(product));

  /// Tambah item manual (nama + harga diketik kasir).
  void addManual({required String namaProduct, required double harga, int qty = 1}) {
    final name = namaProduct.trim();
    if (name.isEmpty || harga <= 0) return;
    _add(CartItem(productId: 0, namaProduct: name, harga: harga, qty: qty, isManual: true));
  }

  void _add(CartItem item) {
    final index = state.items.indexWhere((i) => i.key == item.key);
    if (index >= 0) {
      final items = [...state.items];
      items[index] = items[index].copyWith(qty: items[index].qty + item.qty);
      state = state.copyWith(items: items);
    } else {
      state = state.copyWith(items: [...state.items, item]);
    }
  }

  void increment(String key) {
    final index = state.items.indexWhere((i) => i.key == key);
    if (index < 0) return;
    final items = [...state.items];
    items[index] = items[index].copyWith(qty: items[index].qty + 1);
    state = state.copyWith(items: items);
  }

  void decrement(String key) {
    final index = state.items.indexWhere((i) => i.key == key);
    if (index < 0) return;
    final items = [...state.items];
    if (items[index].qty <= 1) {
      items.removeAt(index);
    } else {
      items[index] = items[index].copyWith(qty: items[index].qty - 1);
    }
    state = state.copyWith(items: items);
  }

  void remove(String key) {
    state = state.copyWith(items: state.items.where((i) => i.key != key).toList());
  }

  void setDiscount(int pct) {
    state = state.copyWith(discountPct: pct.clamp(0, 100), discountAmount: 0);
  }

  /// Diskon nominal bulat (Rp). Mengosongkan mode persen.
  void setDiscountAmount(double amount) {
    final value = amount < 0 ? 0.0 : amount.roundToDouble();
    state = state.copyWith(discountPct: 0, discountAmount: value);
  }

  void setCustomerName(String name) {
    state = state.copyWith(customerName: name);
  }

  void setQueueNumber(String number) {
    state = state.copyWith(queueNumber: number);
  }

  void clear() => state = const CartState();
}

final cartProvider = StateNotifierProvider<CartController, CartState>((ref) {
  return CartController();
});
