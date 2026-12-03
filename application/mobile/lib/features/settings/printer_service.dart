import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Layanan printer: uji koneksi LAN dan cetak teks uji ESC/POS.
class PrinterService {
  PrinterService._();

  /// Cek apakah host:port menerima koneksi TCP (printer LAN umumnya port 9100).
  static Future<({bool ok, String message})> testLan(String host, int port) async {
    Socket? socket;
    try {
      socket = await Socket.connect(host, port, timeout: const Duration(seconds: 5));
      return (ok: true, message: 'Terhubung ke $host:$port');
    } on SocketException catch (e) {
      return (ok: false, message: 'Gagal: ${e.osError?.message ?? e.message}');
    } catch (e) {
      return (ok: false, message: 'Gagal: $e');
    } finally {
      socket?.destroy();
    }
  }

  /// Kirim teks uji ke printer LAN (ESC/POS mentah).
  static Future<({bool ok, String message})> printTestLan(
    String host,
    int port, {
    String title = 'Sanadiq POS',
    String body = 'Tes printer berhasil',
  }) async {
    Socket? socket;
    try {
      socket = await Socket.connect(host, port, timeout: const Duration(seconds: 5));
      socket.add(_escPosTest(title, body));
      await socket.flush();
      await socket.close();
      return (ok: true, message: 'Perintah cetak terkirim ke $host:$port');
    } on SocketException catch (e) {
      return (ok: false, message: 'Gagal: ${e.osError?.message ?? e.message}');
    } catch (e) {
      return (ok: false, message: 'Gagal: $e');
    } finally {
      socket?.destroy();
    }
  }

  /// ESC/POS: init, teks, potong kertas.
  static List<int> _escPosTest(String title, String body) {
    final buffer = <int>[
      0x1B, 0x40, // ESC @ — inisialisasi
      0x1B, 0x61, 0x01, // rata tengah
      0x1B, 0x21, 0x30, // teks besar
      ...ascii.encode(title),
      0x0A,
      0x1B, 0x21, 0x00, // teks normal
      0x1B, 0x61, 0x00, // rata kiri
      ...ascii.encode('--------------------------------'),
      0x0A,
      ...ascii.encode(body),
      0x0A,
      ...ascii.encode(DateTime.now().toString().substring(0, 19)),
      0x0A, 0x0A, 0x0A,
      0x1D, 0x56, 0x00, // potong kertas
    ];
    return buffer;
  }
}
