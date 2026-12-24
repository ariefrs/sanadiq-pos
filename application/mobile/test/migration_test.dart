import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sanadiq_pos/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sqlite_test_override.dart';

/// Skema v1 (sebelum tabel printer ditambahkan).
const _v1Schema = <String>[
  '''
  CREATE TABLE local_products (
    id INTEGER NOT NULL PRIMARY KEY,
    sku TEXT NULL,
    nama_product TEXT NOT NULL,
    category_id INTEGER NULL,
    category_name TEXT NULL,
    satuan TEXT NOT NULL DEFAULT 'Pcs',
    foto TEXT NULL,
    harga REAL NOT NULL DEFAULT 0,
    varian TEXT NULL,
    stok REAL NOT NULL DEFAULT 0,
    is_active INTEGER NOT NULL DEFAULT 1,
    updated_at INTEGER NOT NULL DEFAULT 0
  )''',
  '''
  CREATE TABLE local_categories (
    id INTEGER NOT NULL PRIMARY KEY,
    name TEXT NOT NULL,
    type TEXT NOT NULL DEFAULT 'product'
  )''',
  '''
  CREATE TABLE local_orders (
    id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    client_uuid TEXT NOT NULL UNIQUE,
    order_no TEXT NOT NULL UNIQUE,
    outlet_code TEXT NOT NULL,
    device_code TEXT NOT NULL,
    tgl_order INTEGER NOT NULL,
    sub_total REAL NOT NULL DEFAULT 0,
    discount REAL NOT NULL DEFAULT 0,
    vat REAL NOT NULL DEFAULT 0,
    total REAL NOT NULL DEFAULT 0,
    pembayaran_via TEXT NOT NULL DEFAULT 'Tunai',
    status INTEGER NOT NULL DEFAULT 2,
    jumlah_item INTEGER NOT NULL DEFAULT 0,
    customer_name TEXT NULL,
    sync_status INTEGER NOT NULL DEFAULT 0,
    created_at INTEGER NOT NULL DEFAULT 0
  )''',
  '''
  CREATE TABLE local_order_details (
    id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    order_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL DEFAULT 0,
    nama_product TEXT NOT NULL,
    qty INTEGER NOT NULL DEFAULT 1,
    harga REAL NOT NULL DEFAULT 0,
    sub_total REAL NOT NULL DEFAULT 0,
    total_details REAL NOT NULL DEFAULT 0
  )''',
  '''
  CREATE TABLE local_settings (
    feature_key TEXT NOT NULL PRIMARY KEY,
    name TEXT NOT NULL,
    is_enabled INTEGER NOT NULL DEFAULT 0,
    fee_per_order INTEGER NOT NULL DEFAULT 0
  )''',
  '''
  CREATE TABLE local_meta (
    key TEXT NOT NULL PRIMARY KEY,
    value TEXT NOT NULL
  )''',
];

/// Buat file SQLite berisi skema v1, kembalikan path-nya.
///
/// Memakai file (bukan in-memory) karena database yang sudah ditutup tidak bisa
/// dibuka ulang — sementara AppDatabase harus membuka file yang sama setelah
/// "versi lama" dibuat.
Future<File> buildV1Database({String? lastSequence}) async {
  final dir = await Directory.systemTemp.createTemp('sanadiq_migration_');
  final file = File('${dir.path}/sanadiq_pos.sqlite');

  final executor = NativeDatabase(file);
  await executor.ensureOpen(_NoopUser());
  for (final sql in _v1Schema) {
    await executor.runCustom(sql, const []);
  }
  if (lastSequence != null) {
    await executor.runCustom(
      "INSERT INTO local_meta (key, value) VALUES ('last_sequence', ?)",
      [lastSequence],
    );
  }
  await executor.runCustom('PRAGMA user_version = 1', const []);
  await executor.close();

  return file;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(overrideSqliteLibraryForTests);

  group('Migrasi skema lokal', () {
    test('database baru punya tabel local_printers', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      // Query yang sebelumnya gagal di perangkat pengguna.
      expect(await db.allPrinters(), isEmpty);
    });

    test('database v1 lama (tanpa local_printers) dimigrasi ke v2', () async {
      final file = await buildV1Database();
      addTearDown(() async {
        if (await file.parent.exists()) await file.parent.delete(recursive: true);
      });

      final db = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(db.close);

      // Migrasi harus menambahkan tabel; query ini tadinya melempar
      // "no such table: local_printers".
      expect(await db.allPrinters(), isEmpty, reason: 'tabel harus ada dan kosong');

      // Tabel benar-benar bisa dipakai.
      await db.addPrinter(
        LocalPrintersCompanion.insert(
          name: 'RPP02N',
          type: 'bluetooth',
          address: '68:D7:90:3A:41:8C',
          isDefault: const Value(true),
        ),
      );
      final saved = await db.allPrinters();
      expect(saved.length, 1);
      expect(saved.single.name, 'RPP02N');
      expect(saved.single.isDefault, isTrue);
    });

    test('data lama tetap utuh setelah migrasi', () async {
      final file = await buildV1Database(lastSequence: '42');
      addTearDown(() async {
        if (await file.parent.exists()) await file.parent.delete(recursive: true);
      });

      final db = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(db.close);

      // Migrasi berjalan → data lama tidak hilang.
      expect(await db.getMeta('last_sequence'), '42');
      expect(await db.allPrinters(), isEmpty);
    });
  });
}

/// User minimal untuk `ensureOpen` — test tidak butuh update stream.
class _NoopUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
