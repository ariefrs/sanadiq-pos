import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';

/// Katalog publik untuk onboarding — tarif fitur & paket token dari server.
///
/// Tidak butuh autentikasi: onboarding tampil sebelum pengguna login.
class PublicCatalog {
  const PublicCatalog({
    required this.tokenRate,
    required this.features,
    required this.packages,
    required this.baseTokenPerOrder,
  });

  /// Harga 1 token dalam rupiah (dari tbl_settings BASE_TOKEN_PER_ORDER).
  final int tokenRate;
  final List<PublicFeature> features;
  final List<PublicPackage> packages;

  /// Token dasar per order sukses.
  final int baseTokenPerOrder;

  /// Harga rata-rata per token dari paket termurah (fallback ke tokenRate).
  double get bestPackageRate {
    if (packages.isEmpty) return tokenRate.toDouble();
    final best = packages.reduce((a, b) => a.pricePerToken <= b.pricePerToken ? a : b);
    return best.pricePerToken;
  }

  /// Biaya dalam rupiah untuk sejumlah token.
  int rupiahFor(int tokens) => (tokens * tokenRate).round();
}

class PublicFeature {
  const PublicFeature({required this.key, required this.name, required this.cost});

  final String key;
  final String name;
  final int cost;

  factory PublicFeature.fromJson(Map<String, dynamic> j) => PublicFeature(
        key: j['feature_key'] as String,
        name: j['name'] as String,
        cost: (j['cost'] as num).toInt(),
      );
}

class PublicPackage {
  const PublicPackage({
    required this.code,
    required this.name,
    required this.tokens,
    required this.price,
  });

  final String code;
  final String name;
  final int tokens;
  final double price;

  double get pricePerToken => tokens == 0 ? 0 : price / tokens;

  factory PublicPackage.fromJson(Map<String, dynamic> j) => PublicPackage(
        code: j['code'] as String,
        name: j['name'] as String,
        tokens: (j['tokens'] as num).toInt(),
        price: (j['price'] as num).toDouble(),
      );
}

final publicCatalogProvider = FutureProvider.autoDispose<PublicCatalog>((ref) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/public/catalog');

  return PublicCatalog(
    tokenRate: (res['token_rate'] as num?)?.toInt() ?? 500,
    features: (res['features'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(PublicFeature.fromJson)
        .toList(),
    packages: (res['packages'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(PublicPackage.fromJson)
        .toList(),
    baseTokenPerOrder: (res['base_token_per_order'] as num?)?.toInt() ?? 1,
  );
});
