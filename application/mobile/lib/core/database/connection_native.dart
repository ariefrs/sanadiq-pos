import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Koneksi SQLite native (Android, iOS, Linux, macOS, Windows).
QueryExecutor openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'sanadiq_pos.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
