import 'package:flutter/material.dart';

/// Logo SNDQ (emblem + wordmark).
///
/// Aset logo berupa PNG transparan dalam dua varian warna:
///   - navy  (`sndq_mark.png`, `sndq_logo_white.png` tanpa teks…)
///   - white (`sndq_mark_white.png`, `sndq_logo_white.png`)
///
/// Karena aset sudah transparan, pemilihan varian dilakukan lewat `onDark`
/// (white untuk latar gelap, navy untuk latar terang) — tidak perlu lagi
/// membungkus logo dalam kontainer putih.
class BrandLogo extends StatelessWidget {
  const BrandLogo._({required this.asset, required this.height});

  /// Logo lengkap: emblem + wordmark "SNDQ".
  factory BrandLogo.full({double height = 132, bool onDark = false}) {
    return BrandLogo._(
      asset: onDark
          ? 'assets/images/sndq_logo_white.png'
          : 'assets/images/sndq_mark.png',
      height: height,
    );
  }

  /// Emblem/ikon saja — untuk header/app bar.
  factory BrandLogo.mark({double size = 32, bool onDark = false}) {
    return BrandLogo._(
      asset: onDark
          ? 'assets/images/sndq_mark_white.png'
          : 'assets/images/sndq_mark.png',
      height: size,
    );
  }

  final String asset;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Logo SNDQ',
    );
  }
}