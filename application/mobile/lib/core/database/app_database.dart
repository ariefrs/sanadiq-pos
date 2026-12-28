import 'package:drift/drift.dart';

import 'connection.dart';

part 'app_database.g.dart';

/// Katalog produk yang di-cache dari server untuk mode offline.
class LocalProducts extends Table {
  IntColumn get id => integer()();
  TextColumn get sku => text().nullable()();
  TextColumn get namaProduct => text()();
  IntColumn get categoryId => integer().nullable()();
  TextColumn get categoryName => text().nullable()();
  TextColumn get satuan => text().withDefault(const Constant('Pcs'))();
  TextColumn get foto => text().nullable()();
  RealColumn get harga => real().withDefault(const Constant(0))();
  TextColumn get varian => text().nullable()();
  RealColumn get stok => real().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalCategories extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();
  TextColumn get type => text().withDefault(const Constant('product'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Antrean transaksi offline. `syncStatus`: 0 = lokal, 1 = tersinkron, 2 = konflik.
class LocalOrders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get clientUuid => text().unique()();
  TextColumn get orderNo => text().unique()();
  TextColumn get outletCode => text()();
  TextColumn get deviceCode => text()();
  DateTimeColumn get tglOrder => dateTime()();
  RealColumn get subTotal => real().withDefault(const Constant(0))();
  RealColumn get discount => real().withDefault(const Constant(0))();
  IntColumn get discountPct => integer().withDefault(const Constant(0))();
  RealColumn get vat => real().withDefault(const Constant(0))();
  RealColumn get total => real().withDefault(const Constant(0))();
  TextColumn get pembayaranVia => text().withDefault(const Constant('Tunai'))();
  IntColumn get status => integer().withDefault(const Constant(2))();
  IntColumn get jumlahItem => integer().withDefault(const Constant(0))();
  IntColumn get queueNumber => integer().nullable()();
  TextColumn get customerName => text().nullable()();
  IntColumn get syncStatus => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class LocalOrderDetails extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId => integer().references(LocalOrders, #id, onDelete: KeyAction.cascade)();
  IntColumn get productId => integer().withDefault(const Constant(0))();
  TextColumn get namaProduct => text()();
  IntColumn get qty => integer().withDefault(const Constant(1))();
  RealColumn get harga => real().withDefault(const Constant(0))();
  RealColumn get subTotal => real().withDefault(const Constant(0))();
  RealColumn get totalDetails => real().withDefault(const Constant(0))();
}

/// Fitur modular yang aktif (hasil sinkron dari /settings/catalog).
class LocalSettings extends Table {
  TextColumn get featureKey => text()();
  TextColumn get name => text()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(false))();
  IntColumn get feePerOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {featureKey};
}

/// Key-value lokal: last_sequence perangkat, kode merchant, outlet, dsb.
class LocalMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Printer struk tersimpan (Bluetooth atau LAN).
class LocalPrinters extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get type => text()(); // 'bluetooth' | 'lan'
  TextColumn get address => text()(); // MAC (BT) atau IP (LAN)
  IntColumn get port => integer().withDefault(const Constant(9100))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [
  LocalProducts,
  LocalCategories,
  LocalOrders,
  LocalOrderDetails,
  LocalSettings,
  LocalMeta,
  LocalPrinters,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          // v1 → v2: tabel printer ditambahkan setelah rilis pertama.
          // Database lama di perangkat tidak memilikinya, sehingga query
          // SELECT ... FROM local_printers gagal dengan "no such table".
          if (from < 2) {
            await m.createTable(localPrinters);
          }
          // v2 → v3: kolom queue_number di local_orders (nama pelanggan &
          // nomor antrean di keranjang kasir).
          if (from < 3) {
            await m.addColumn(localOrders, localOrders.queueNumber);
          }
          // v3 → v4: kolom discount_pct di local_orders (diskon persen).
          if (from < 4) {
            await m.addColumn(localOrders, localOrders.discountPct);
          }
        },
        beforeOpen: (details) async {
          // Jaring pengaman: bila migrasi terlewat (mis. file DB lama dari
          // cadangan), pastikan tabel ada sebelum query pertama dijalankan.
          await customStatement(
            'CREATE TABLE IF NOT EXISTS local_printers ('
            'id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
            'name TEXT NOT NULL, '
            'type TEXT NOT NULL, '
            'address TEXT NOT NULL, '
            'port INTEGER NOT NULL DEFAULT 9100, '
            'is_default INTEGER NOT NULL DEFAULT 0, '
            'created_at INTEGER NOT NULL DEFAULT 0)',
          );
          await customStatement('PRAGMA foreign_keys = ON');
          // v2 → v3: kolom queue_number pada local_orders (cadangan bila
          // migrasi onUpgrade terlewat pada DB lama).
          await customStatement(
            'ALTER TABLE local_orders ADD COLUMN queue_number INTEGER NULL',
          ).catchError((_) {});
          // v3 → v4: kolom discount_pct (cadangan, idem).
          await customStatement(
            'ALTER TABLE local_orders ADD COLUMN discount_pct INTEGER NOT NULL DEFAULT 0',
          ).catchError((_) {});
        },
      );

  // ---------------- Meta ----------------

  Future<String?> getMeta(String key) async {
    final row = await (select(localMeta)..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setMeta(String key, String value) async {
    await into(localMeta).insertOnConflictUpdate(LocalMetaCompanion.insert(key: key, value: value));
  }

  // ---------------- Katalog ----------------

  Future<void> replaceCatalog({
    required List<LocalProductsCompanion> products,
    required List<LocalCategoriesCompanion> categories,
  }) async {
    await transaction(() async {
      await delete(localProducts).go();
      await delete(localCategories).go();
      await batch((b) {
        b.insertAll(localCategories, categories, mode: InsertMode.insertOrReplace);
        b.insertAll(localProducts, products, mode: InsertMode.insertOrReplace);
      });
    });
  }

  Future<List<LocalProduct>> searchProducts({String query = '', int? categoryId}) {
    final q = select(localProducts)..where((t) => t.isActive.equals(true));
    if (categoryId != null) {
      q.where((t) => t.categoryId.equals(categoryId));
    }
    if (query.trim().isNotEmpty) {
      final like = '%${query.trim()}%';
      q.where((t) => t.namaProduct.like(like) | t.sku.like(like));
    }
    q.orderBy([(t) => OrderingTerm.asc(t.namaProduct)]);
    return q.get();
  }

  Future<List<LocalCategory>> allCategories() => select(localCategories).get();

  /// Kurangi stok produk lokal setelah penjualan (offline-first), sehingga
  /// daftar produk di POS langsung mencerminkan stok terkini sebelum server
  /// menyusul lewat `pullCatalog`. `deltas` = peta productId → jumlah terjual.
  Future<void> decrementStock(Map<int, int> deltas) async {
    final entries = deltas.entries.where((e) => e.key > 0 && e.value > 0).toList();
    if (entries.isEmpty) return;
    await transaction(() async {
      for (final e in entries) {
        final row = await (select(localProducts)..where((t) => t.id.equals(e.key)))
            .getSingleOrNull();
        if (row == null) continue;
        await (update(localProducts)..where((t) => t.id.equals(e.key)))
            .write(LocalProductsCompanion(stok: Value(row.stok - e.value)));
      }
    });
  }

  // ---------------- Order ----------------

  Future<int> countUnsyncedOrders() async {
    final count = countAll();
    final q = selectOnly(localOrders)..addColumns([count])..where(localOrders.syncStatus.equals(0));
    final row = await q.getSingle();
    return row.read(count) ?? 0;
  }

  Future<List<LocalOrder>> unsyncedOrders({int limit = 50}) {
    return (select(localOrders)
          ..where((t) => t.syncStatus.equals(0))
          ..orderBy([(t) => OrderingTerm.asc(t.id)])
          ..limit(limit))
        .get();
  }

  Future<List<LocalOrderDetail>> detailsFor(int orderId) {
    return (select(localOrderDetails)..where((t) => t.orderId.equals(orderId))).get();
  }

  Future<List<LocalOrder>> recentOrders({int limit = 20}) {
    return (select(localOrders)
          ..orderBy([(t) => OrderingTerm.desc(t.id)])
          ..limit(limit))
        .get();
  }

  Future<void> markSynced(List<String> clientUuids) async {
    if (clientUuids.isEmpty) return;
    await (update(localOrders)..where((t) => t.clientUuid.isIn(clientUuids)))
        .write(const LocalOrdersCompanion(syncStatus: Value(1)));
  }

  /// Simpan order + detail secara atomik, sekaligus menaikkan last_sequence perangkat.
  Future<int> insertOrder({
    required LocalOrdersCompanion order,
    required List<LocalOrderDetailsCompanion> details,
  }) {
    return transaction(() async {
      final id = await into(localOrders).insert(order);
      await batch((b) {
        b.insertAll(
          localOrderDetails,
          details.map((d) => d.copyWith(orderId: Value(id))).toList(),
        );
      });
      return id;
    });
  }

  // ---------------- Settings ----------------

  Future<void> replaceSettings(List<LocalSettingsCompanion> rows) async {
    await transaction(() async {
      await delete(localSettings).go();
      await batch((b) => b.insertAll(localSettings, rows, mode: InsertMode.insertOrReplace));
    });
  }

  Future<bool> isFeatureEnabled(String featureKey) async {
    final row = await (select(localSettings)..where((t) => t.featureKey.equals(featureKey)))
        .getSingleOrNull();
    return row?.isEnabled ?? false;
  }

  Future<void> clearAll() async {
    await transaction(() async {
      await delete(localOrderDetails).go();
      await delete(localOrders).go();
      await delete(localProducts).go();
      await delete(localCategories).go();
      await delete(localSettings).go();
      // JANGAN menghapus `last_sequence`: counter ini bersifat per-perangkat dan
      // harus tetap monotonik meski pengguna logout/sesi berakhir. Bila ikut
      // terhapus, perangkat akan menghasilkan order_no {SEQ_4} yang sama lagi
      // (tabrakan "duplicate order_no" di server).
      await (delete(localMeta)..where((t) => t.key.isNotValue('last_sequence'))).go();
      await delete(localPrinters).go();
    });
  }

  // ---------------- Printer ----------------

  Future<List<LocalPrinter>> allPrinters() {
    return (select(localPrinters)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
  }

  Future<int> addPrinter(LocalPrintersCompanion printer) async {
    return transaction(() async {
      if (printer.isDefault.present && printer.isDefault.value) {
        await update(localPrinters).write(const LocalPrintersCompanion(isDefault: Value(false)));
      }
      return into(localPrinters).insert(printer);
    });
  }

  Future<void> setDefaultPrinter(int id) async {
    await transaction(() async {
      await update(localPrinters).write(const LocalPrintersCompanion(isDefault: Value(false)));
      await (update(localPrinters)..where((t) => t.id.equals(id)))
          .write(const LocalPrintersCompanion(isDefault: Value(true)));
    });
  }

  Future<void> deletePrinter(int id) async {
    await (delete(localPrinters)..where((t) => t.id.equals(id))).go();
  }
}
