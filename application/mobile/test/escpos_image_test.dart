import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sanadiq_pos/core/utils/escpos_image.dart';

void main() {
  test('EscPosImageEncoder menghasilkan raster GS v 0 dengan payload utuh', () {
    // Bangun PNG kecil 4x4: hitam penuh.
    final src = img.Image(width: 4, height: 4);
    img.fill(src, color: img.ColorRgb8(0, 0, 0));
    final png = Uint8List.fromList(img.encodePng(src));

    final raster = EscPosImageEncoder.encode(png);

    expect(raster, isNotEmpty);
    // Header GS v 0: 1D 76 30 00 ...
    expect(raster.sublist(0, 4), <int>[0x1D, 0x76, 0x30, 0x00]);
    // Lebar raster = 48 byte (384 dot), tinggi = 4 baris.
    expect(raster[4], 48); // xL
    expect(raster[5], 0); // xH
    expect(raster[6], 4); // yL
    expect(raster[7], 0); // yH
    // 8 byte header + 48*4 data = 200 byte.
    expect(raster.length, 8 + 48 * 4);
    // Data tidak semuanya nol (ada dot hitam).
    expect(raster.skip(8).any((b) => b != 0), isTrue);
  });

  test('gambar lebih lebar dari 384 dot di-shrink agar muat', () {
    final src = img.Image(width: 1024, height: 512);
    img.fill(src, color: img.ColorRgb8(0, 0, 0));
    final png = Uint8List.fromList(img.encodePng(src));

    final raster = EscPosImageEncoder.encode(png);

    expect(raster, isNotEmpty);
    expect(raster[4], 48); // tetap 48 byte per baris
    final height = raster[6] | (raster[7] << 8);
    expect(height, lessThanOrEqualTo(EscPosImageEncoder.maxImageDots));
    expect(raster.length, 8 + 48 * height);
  });

  test('decode gagal -> list kosong (tidak crash)', () {
    final junk = Uint8List.fromList(List<int>.generate(64, (i) => i));
    expect(EscPosImageEncoder.encode(junk), isEmpty);
  });
}