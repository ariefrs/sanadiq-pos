import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// Koneksi SQLite untuk web/PWA (sqlite3.wasm + drift_worker.js).
///
/// Aset wajib ada di `web/`:
///   - sqlite3.wasm
///   - drift_worker.js
/// Lihat `tool/fetch_drift_web_assets.sh`.
QueryExecutor openConnection() {
  return LazyDatabase(() async {
    final result = await WasmDatabase.open(
      databaseName: 'sanadiq_pos',
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.js'),
    );
    return result.resolvedExecutor;
  });
}
