import 'dart:ffi';
import 'dart:io';

import 'package:sqlite3/open.dart';

/// drift/native memuat libsqlite3 lewat FFI. Di host Linux (CI/dev) biasanya
/// hanya tersedia `libsqlite3.so.0` tanpa symlink `libsqlite3.so` (yang
/// cuma ada bila paket libsqlite3-dev terpasang). Override ini membuat tes
/// tetap jalan tanpa dependensi sistem tambahan.
void overrideSqliteLibraryForTests() {
  if (Platform.isLinux) {
    open.overrideFor(
      OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'),
    );
  }
}