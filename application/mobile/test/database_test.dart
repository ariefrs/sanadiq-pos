import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sanadiq_pos/core/database/app_database.dart';
import 'package:sanadiq_pos/core/utils/order_number_generator.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sqlite_test_override.dart';

void main() {
  late AppDatabase db;

  setUpAll(overrideSqliteLibraryForTests);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('AppDatabase — antrean offline', () {
    test('order + detail tersimpan dan terhitung sebagai belum tersinkron', () async {
      final orderId = await db.insertOrder(
        order: LocalOrdersCompanion.insert(
          clientUuid: 'KPKN-01-abc',
          orderNo: 'KPKN-ORD-261118-01-D1-0001',
          outletCode: 'KPKN-OUT-01',
          deviceCode: 'D1',
          tglOrder: DateTime(2026, 11, 18, 10),
          subTotal: const Value(43000),
          total: const Value(43000),
          jumlahItem: const Value(2),
        ),
        details: [
          LocalOrderDetailsCompanion.insert(
            orderId: 0,
            productId: const Value(1),
            namaProduct: 'Es Kopi Susu Aren',
            qty: const Value(1),
            harga: const Value(18000),
            subTotal: const Value(18000),
            totalDetails: const Value(18000),
          ),
          LocalOrderDetailsCompanion.insert(
            orderId: 0,
            productId: const Value(2),
            namaProduct: 'Caramel Macchiato',
            qty: const Value(1),
            harga: const Value(25000),
            subTotal: const Value(25000),
            totalDetails: const Value(25000),
          ),
        ],
      );

      expect(orderId, greaterThan(0));
      expect(await db.countUnsyncedOrders(), 1);

      final details = await db.detailsFor(orderId);
      expect(details.length, 2);
      expect(details.map((d) => d.orderId).toSet(), {orderId});
    });

    test('markSynced hanya menandai uuid yang dikembalikan server', () async {
      for (var i = 1; i <= 3; i++) {
        await db.insertOrder(
          order: LocalOrdersCompanion.insert(
            clientUuid: 'KPKN-01-$i',
            orderNo: 'KPKN-ORD-261118-01-D1-000$i',
            outletCode: 'KPKN-OUT-01',
            deviceCode: 'D1',
            tglOrder: DateTime(2026, 11, 18, 10, i),
          ),
          details: const [],
        );
      }

      expect(await db.countUnsyncedOrders(), 3);

      await db.markSynced(['KPKN-01-1', 'KPKN-01-3']);

      expect(await db.countUnsyncedOrders(), 1);
      final remaining = await db.unsyncedOrders();
      expect(remaining.single.clientUuid, 'KPKN-01-2');
    });

    test('markSynced dengan daftar kosong tidak mengubah apa pun', () async {
      await db.insertOrder(
        order: LocalOrdersCompanion.insert(
          clientUuid: 'KPKN-01-x',
          orderNo: 'KPKN-ORD-261118-01-D1-0009',
          outletCode: 'KPKN-OUT-01',
          deviceCode: 'D1',
          tglOrder: DateTime(2026, 11, 18),
        ),
        details: const [],
      );

      await db.markSynced([]);
      expect(await db.countUnsyncedOrders(), 1);
    });
  });

  group('AppDatabase — katalog', () {
    test('pencarian mencocokkan nama dan SKU, filter kategori bekerja', () async {
      await db.replaceCatalog(
        products: [
          LocalProductsCompanion.insert(
            id: const Value(1),
            sku: const Value('KPKN-PRD-KOP-0001'),
            namaProduct: 'Es Kopi Susu Aren',
            categoryId: const Value(1),
            categoryName: const Value('Kopi'),
            harga: const Value(18000),
          ),
          LocalProductsCompanion.insert(
            id: const Value(2),
            sku: const Value('KPKN-PRD-PAS-0002'),
            namaProduct: 'Croissant Butter',
            categoryId: const Value(2),
            categoryName: const Value('Pastry'),
            harga: const Value(20000),
          ),
        ],
        categories: [
          LocalCategoriesCompanion.insert(id: const Value(1), name: 'Kopi'),
          LocalCategoriesCompanion.insert(id: const Value(2), name: 'Pastry'),
        ],
      );

      expect((await db.searchProducts()).length, 2);
      expect((await db.searchProducts(query: 'kopi')).single.namaProduct, 'Es Kopi Susu Aren');
      expect((await db.searchProducts(query: 'PAS-0002')).single.namaProduct, 'Croissant Butter');
      expect((await db.searchProducts(categoryId: 2)).single.namaProduct, 'Croissant Butter');
      expect((await db.allCategories()).length, 2);
    });

    test('produk nonaktif tidak muncul di katalog kasir', () async {
      await db.replaceCatalog(
        products: [
          LocalProductsCompanion.insert(
            id: const Value(1),
            namaProduct: 'Produk Aktif',
            isActive: const Value(true),
          ),
          LocalProductsCompanion.insert(
            id: const Value(2),
            namaProduct: 'Produk Arsip',
            isActive: const Value(false),
          ),
        ],
        categories: const [],
      );

      final visible = await db.searchProducts();
      expect(visible.length, 1);
      expect(visible.single.namaProduct, 'Produk Aktif');
    });
  });

  group('OrderNumberGenerator', () {
    test('menaikkan sequence secara atomik dan memakai format spec', () async {
      final generator = OrderNumberGenerator(db);

      final first = await generator.next(
        merchantCode: 'KPKN',
        outletCode: 'KPKN-OUT-01',
        deviceCode: 'D1',
        now: DateTime(2026, 11, 18, 10),
      );
      final second = await generator.next(
        merchantCode: 'KPKN',
        outletCode: 'KPKN-OUT-01',
        deviceCode: 'D1',
        now: DateTime(2026, 11, 18, 10),
      );

      expect(first.orderNo, 'KPKN-ORD-261118100000-01-D1-0001');
      expect(second.orderNo, 'KPKN-ORD-261118100000-01-D1-0002');
      expect(first.clientUuid, startsWith('KPKN-01-'));
      expect(first.clientUuid.length, 'KPKN-01-'.length + 36);
      expect(first.clientUuid, isNot(second.clientUuid));
    });

    test('syncSequence tidak menurunkan sequence lokal', () async {
      final generator = OrderNumberGenerator(db);

      await generator.next(
        merchantCode: 'KPKN',
        outletCode: 'KPKN-OUT-01',
        deviceCode: 'D1',
        now: DateTime(2026, 11, 18),
      );

      await generator.syncSequence(5);
      final after = await generator.next(
        merchantCode: 'KPKN',
        outletCode: 'KPKN-OUT-01',
        deviceCode: 'D1',
        now: DateTime(2026, 11, 18),
      );
      expect(after.orderNo, endsWith('-0006'));

      await generator.syncSequence(2); // lebih kecil: diabaikan
      final again = await generator.next(
        merchantCode: 'KPKN',
        outletCode: 'KPKN-OUT-01',
        deviceCode: 'D1',
        now: DateTime(2026, 11, 18),
      );
      expect(again.orderNo, endsWith('-0007'));
    });
  });

  group('AppDatabase — clearAll mempertahankan last_sequence', () {
    test('logout/sesi berakhir tidak me-reset counter nomor order', () async {
      final generator = OrderNumberGenerator(db);

      final before = await generator.next(
        merchantCode: 'KPKN',
        outletCode: 'KPKN-OUT-01',
        deviceCode: 'D1',
        now: DateTime(2026, 11, 18, 12, 0),
      );
      expect(before.orderNo, endsWith('-0001'));

      await db.clearAll();

      final after = await generator.next(
        merchantCode: 'KPKN',
        outletCode: 'KPKN-OUT-01',
        deviceCode: 'D1',
        now: DateTime(2026, 11, 18, 12, 0),
      );
      // Counter TIDAK kembali ke 0001 — kalau kembali, order_no bentrok di server.
      expect(after.orderNo, endsWith('-0002'));
    });
  });
}
