import 'package:sanadiq_pos/core/database/app_database.dart';
import 'package:sanadiq_pos/core/theme/app_colors.dart';
import 'package:sanadiq_pos/features/pos/cart_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hitung rasio kontras WCAG 2.1 (relative luminance).
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Kontras WCAG Navy & Crimson', () {
    test('putih di atas navy (midnight) lulus AA (>= 4.5)', () {
      expect(_contrast(Colors.white, AppColors.midnight), greaterThanOrEqualTo(4.5));
    });

    test('putih di atas crimson (mint) lulus AA (>= 4.5)', () {
      expect(_contrast(Colors.white, AppColors.mint), greaterThanOrEqualTo(4.5));
    });

    test('navy (midnight) di atas canvas (cloudWhite) lulus AA (>= 4.5)', () {
      expect(_contrast(AppColors.midnight, AppColors.cloudWhite), greaterThanOrEqualTo(4.5));
    });

    test('teks midnight di atas amber lulus AA (>= 4.5)', () {
      expect(_contrast(AppColors.amber, AppColors.midnight), greaterThanOrEqualTo(4.5));
    });

    test('mintDark (navy) di atas cloudWhite lulus AA (>= 4.5)', () {
      expect(_contrast(AppColors.mintDark, AppColors.cloudWhite), greaterThanOrEqualTo(4.5));
    });

    test('cyanDark di atas cloudWhite lulus AA (>= 4.5)', () {
      expect(_contrast(AppColors.cyanDark, AppColors.cloudWhite), greaterThanOrEqualTo(4.5));
    });

    test('amberDark di atas cloudWhite lulus AA (>= 4.5)', () {
      expect(_contrast(AppColors.amberDark, AppColors.cloudWhite), greaterThanOrEqualTo(4.5));
    });

    test('putih di atas error (crimson) lulus AA (>= 4.5)', () {
      expect(_contrast(Colors.white, AppColors.error), greaterThanOrEqualTo(4.5));
    });

    test('KOMBINASI TERLARANG: crimson (mint) di atas navy (midnight) gagal AA', () {
      expect(_contrast(AppColors.mint, AppColors.midnight), lessThan(4.5));
    });

    test('token kanonik Navy & Crimson sesuai design', () {
      expect(AppColors.primary.toARGB32(), 0xFF0B1749);
      expect(AppColors.primaryContainer.toARGB32(), 0xFF960807);
      expect(AppColors.surface.toARGB32(), 0xFFF6F7FB);
      expect(AppColors.inverseSurface.toARGB32(), 0xFF0B1749);
    });
  });

  group('BillingState', () {
    test('memetakan nilai 0..3 dengan benar', () {
      expect(BillingState.fromValue(0), BillingState.active);
      expect(BillingState.fromValue(1), BillingState.low);
      expect(BillingState.fromValue(2), BillingState.grace);
      expect(BillingState.fromValue(3), BillingState.suspended);
    });

    test('nilai tidak dikenal jatuh ke active', () {
      expect(BillingState.fromValue(null), BillingState.active);
      expect(BillingState.fromValue(99), BillingState.active);
    });

    test('fitur terkunci pada grace dan suspended', () {
      expect(BillingState.active.featuresLocked, isFalse);
      expect(BillingState.low.featuresLocked, isFalse);
      expect(BillingState.grace.featuresLocked, isTrue);
      expect(BillingState.suspended.featuresLocked, isTrue);
    });

    test('order diblokir hanya saat suspended', () {
      expect(BillingState.grace.ordersBlocked, isFalse);
      expect(BillingState.suspended.ordersBlocked, isTrue);
    });

    test('teks badge memakai warna foreground kontras', () {
      expect(BillingState.suspended.foreground, Colors.white);
      expect(BillingState.active.foreground, Colors.white);
      expect(BillingState.grace.foreground, AppColors.midnight);
    });
  });

  group('Cart', () {
    test('menambah item yang sama menaikkan qty, bukan duplikasi baris', () {
      final controller = CartController();
      final product = _product(id: 1, harga: 18000);

      controller.addProduct(product);
      controller.addProduct(product);

      expect(controller.state.items.length, 1);
      expect(controller.state.items.first.qty, 2);
      expect(controller.state.subTotal, 36000);
      expect(controller.state.itemCount, 2);
    });

    test('decrement menghapus baris saat qty mencapai 0', () {
      final controller = CartController();
      final product = _product(id: 1, harga: 10000);

      controller.addProduct(product);
      controller.decrement(CartItem.fromProduct(product).key);

      expect(controller.state.isEmpty, isTrue);
    });

    test('diskon persen dihitung dari subtotal', () {
      final controller = CartController();
      controller.addProduct(_product(id: 1, harga: 50000));
      controller.setDiscount(10);

      expect(controller.state.discount, 5000);
      expect(controller.state.total, 45000);
    });

    test('diskon dijepit pada rentang 0..100', () {
      final controller = CartController();
      controller.setDiscount(150);
      expect(controller.state.discountPct, 100);
      controller.setDiscount(-5);
      expect(controller.state.discountPct, 0);
    });

    test('clear mengosongkan keranjang', () {
      final controller = CartController();
      controller.addProduct(_product(id: 1, harga: 1000));
      controller.clear();
      expect(controller.state.isEmpty, isTrue);
      expect(controller.state.total, 0);
    });

    test('item manual (tanpa katalog) bisa ditambahkan', () {
      final controller = CartController();
      controller.addManual(namaProduct: 'Soto Betawi', harga: 20000, qty: 2);

      expect(controller.state.items.length, 1);
      final item = controller.state.items.single;
      expect(item.productId, 0);
      expect(item.isManual, isTrue);
      expect(item.namaProduct, 'Soto Betawi');
      expect(item.qty, 2);
      expect(controller.state.total, 40000);
    });

    test('item manual dengan nama & harga sama digabung', () {
      final controller = CartController();
      controller.addManual(namaProduct: 'Es Teh', harga: 5000);
      controller.addManual(namaProduct: 'Es Teh', harga: 5000);

      expect(controller.state.items.length, 1);
      expect(controller.state.items.single.qty, 2);
      expect(controller.state.total, 10000);
    });

    test('item manual dengan harga berbeda menjadi baris terpisah', () {
      final controller = CartController();
      controller.addManual(namaProduct: 'Kopi', harga: 15000);
      controller.addManual(namaProduct: 'Kopi', harga: 18000);

      expect(controller.state.items.length, 2);
      expect(controller.state.total, 33000);
    });

    test('item manual ditolak bila nama kosong atau harga 0', () {
      final controller = CartController();
      controller.addManual(namaProduct: '   ', harga: 10000);
      controller.addManual(namaProduct: 'Kopi', harga: 0);
      expect(controller.state.isEmpty, isTrue);
    });

    test('item katalog dan manual bisa bercampur', () {
      final controller = CartController();
      controller.addProduct(_product(id: 7, harga: 18000));
      controller.addManual(namaProduct: 'Tambahan', harga: 2000);

      expect(controller.state.items.length, 2);
      expect(controller.state.total, 20000);
      expect(controller.state.itemCount, 2);
    });

    test('decrement memakai key sehingga item manual ikut terhapus', () {
      final controller = CartController();
      controller.addManual(namaProduct: 'Roti', harga: 8000);
      final key = controller.state.items.single.key;

      controller.decrement(key);
      expect(controller.state.isEmpty, isTrue);
    });
  });
}

/// Helper: LocalProduct butuh banyak kolom; cukup yang dipakai keranjang.
LocalProduct _product({required int id, required double harga}) {
  return LocalProduct(
    id: id,
    sku: 'TEST-$id',
    namaProduct: 'Produk $id',
    categoryId: null,
    categoryName: null,
    satuan: 'Pcs',
    foto: null,
    harga: harga,
    varian: null,
    stok: 10,
    isActive: true,
    updatedAt: DateTime(2026, 1, 1),
  );
}
