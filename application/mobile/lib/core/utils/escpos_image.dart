import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Enkoder raster gambar untuk printer thermal ESC/POS (perintah `GS v 0`).
///
/// Gambar diubah menjadi bitmap 1-bit (hitam-putih), di-shrink agar muat di
/// lebar cetak 58mm (384 dot), lalu dikemas sebagai blok raster dengan padding
/// kiri agar logo tampil di tengah. Printer menerima blok ini apa adanya.
class EscPosImageEncoder {
  const EscPosImageEncoder._();

  /// Lebar cetak 58mm = 384 dot = 48 byte; 80mm = 576 dot = 72 byte.
  /// Asumsi 58mm (paling umum untuk struk UMKM). Logo dipusatkan di lebar ini.
  static const int paperWidthDots = 384;
  static const int paperWidthBytes = paperWidthDots ~/ 8; // 48

  /// Batas logo agar struk tidak memanjang berlebihan (max lebar/tinggi dot).
  static const int maxImageDots = 384;

  /// Threshold luminance: nilai di bawah ini dianggap tinta (dot hitam).
  static const int inkThreshold = 140;

  /// Ubah byte gambar (JPG/PNG/WEBP) menjadi payload raster ESC/POS yang
  /// terpusat. Mengembalikan list kosong bila decode gagal.
  static List<int> encode(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return const <int>[];

    // Jangan perbesar logo kecil; hanya perkecil bila melebihi batas.
    final scale = _clampScale(decoded.width, decoded.height);
    final w = (decoded.width * scale).round().clamp(1, maxImageDots);
    final h = (decoded.height * scale).round().clamp(1, maxImageDots);

    final resized = img.copyResize(
      decoded,
      width: w,
      height: h,
      interpolation: img.Interpolation.average,
    );

    // Bitmap: 1 bit per dot, MSB = dot paling kiri, per baris atas-ke-bawah.
    final widthBytes = (w + 7) ~/ 8;
    final leftPad = ((paperWidthBytes - widthBytes) / 2).floor().clamp(0, paperWidthBytes);
    final rows = <int>[];

    for (var y = 0; y < h; y++) {
      final row = Uint8List(paperWidthBytes);
      for (var x = 0; x < w; x++) {
        final p = resized.getPixel(x, y);
        final a = p.a.toInt();
        // Piksel transparan dianggap putih (tanpa tinta).
        if (a < 128) continue;
        final lum = 0.299 * p.r.toDouble() + 0.587 * p.g.toDouble() + 0.114 * p.b.toDouble();
        if (lum < inkThreshold) {
          row[leftPad + (x >> 3)] |= (0x80 >> (x & 7));
        }
      }
      rows.addAll(row);
    }

    // GS v 0  m=0  xL xH yL yH  d1...dk
    return <int>[
      0x1D, 0x76, 0x30, 0x00,
      paperWidthBytes & 0xFF, (paperWidthBytes >> 8) & 0xFF,
      h & 0xFF, (h >> 8) & 0xFF,
      ...rows,
    ];
  }

  static double _clampScale(int w, int h) {
    final sW = w > maxImageDots ? maxImageDots / w : 1.0;
    final sH = h > maxImageDots ? maxImageDots / h : 1.0;
    return sW < sH ? sW : sH;
  }
}