import 'package:flutter/material.dart';

/// Logo Sanadiq POS.
///
/// Aset logo berlatar putih solid (JPEG asli), jadi di atas permukaan gelap
/// logo selalu ditempatkan di dalam kontainer putih bersudut membulat agar
/// tidak tampak sebagai kotak putih yang menempel.
class BrandLogo extends StatelessWidget {
  const BrandLogo._({
    required this.asset,
    required this.height,
    this.onDark = false,
    this.padding = EdgeInsets.zero,
    this.radius = 16,
  });

  /// Logo lengkap: ikon + wordmark "Sanadiq POS" + tagline.
  factory BrandLogo.full({
    double height = 132,
    bool onDark = false,
    EdgeInsets padding = const EdgeInsets.all(16),
    double radius = 20,
  }) {
    return BrandLogo._(
      asset: 'assets/images/sanadiq_logo.png',
      height: height,
      onDark: onDark,
      padding: padding,
      radius: radius,
    );
  }

  /// Ikon saja — untuk header/app bar.
  factory BrandLogo.mark({
    double size = 32,
    bool onDark = false,
    EdgeInsets padding = const EdgeInsets.all(4),
    double radius = 8,
  }) {
    return BrandLogo._(
      asset: 'assets/images/sanadiq_icon.png',
      height: size,
      onDark: onDark,
      padding: padding,
      radius: radius,
    );
  }

  final String asset;
  final double height;
  final bool onDark;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      asset,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Logo Sanadiq POS',
    );

    if (!onDark) return image;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: image,
    );
  }
}
