import 'package:uuid/uuid.dart';

import '../database/app_database.dart';

/// Generator nomor dokumen lokal (offline).
///
/// Format (`.agents/rules/database-and-naming.md`):
///   order_no    : {MC}-ORD-{YYMMDDHHMMSS}-{OUT_2}-{DEV_2}-{SEQ_4}
///   client_uuid : {MC}-{OUT_2}-{UUID_V4}
///
/// Komponen waktu (detik) membuat nomor order hampir unik bahkan bila
/// `last_sequence` lokal hilang/reset (mis. logout, reinstall). `SEQ_4` tetap
/// menjadi pembeda final untuk dua order pada detik yang sama di perangkat
/// yang sama.
class OrderNumberGenerator {
  OrderNumberGenerator(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();
  static const _kLastSequence = 'last_sequence';

  /// Ambil & naikkan `last_sequence` secara atomik, lalu bentuk nomor order.
  Future<({String orderNo, String clientUuid})> next({
    required String merchantCode,
    required String outletCode,
    required String deviceCode,
    DateTime? now,
  }) async {
    final date = now ?? DateTime.now();
    final outletSeq = _outletSequence(outletCode);
    final yymmddhhmmss = _formatYymmddHhmmss(date);

    final seq = await _db.transaction(() async {
      final current = int.tryParse(await _db.getMeta(_kLastSequence) ?? '0') ?? 0;
      final next = current + 1;
      await _db.setMeta(_kLastSequence, next.toString());
      return next;
    });

    final orderNo =
        '$merchantCode-ORD-$yymmddhhmmss-${_pad(outletSeq, 2)}-$deviceCode-${_pad(seq, 4)}';
    final clientUuid = '$merchantCode-${_pad(outletSeq, 2)}-${_uuid.v4()}';

    return (orderNo: orderNo, clientUuid: clientUuid);
  }

  /// Sinkronkan sequence lokal dengan nomor terakhir dari server (mis. setelah login).
  Future<void> syncSequence(int serverLastSequence) async {
    final current = int.tryParse(await _db.getMeta(_kLastSequence) ?? '0') ?? 0;
    if (serverLastSequence > current) {
      await _db.setMeta(_kLastSequence, serverLastSequence.toString());
    }
  }

  static int _outletSequence(String outletCode) {
    final match = RegExp(r'-(\d{2})$').firstMatch(outletCode);
    return match != null ? int.parse(match.group(1)!) : 1;
  }

  static String _formatYymmddHhmmss(DateTime date) {
    final yy = (date.year % 100).toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    final hh = date.hour.toString().padLeft(2, '0');
    final mi = date.minute.toString().padLeft(2, '0');
    final ss = date.second.toString().padLeft(2, '0');
    return '$yy$mm$dd$hh$mi$ss';
  }

  static String _pad(int value, int length) => value.toString().padLeft(length, '0');
}
