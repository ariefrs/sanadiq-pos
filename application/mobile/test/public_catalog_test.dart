import 'package:sanadiq_pos/features/onboarding/public_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PublicCatalog', () {
    PublicCatalog catalog({int rate = 500, List<PublicPackage>? packages}) => PublicCatalog(
          tokenRate: rate,
          features: const [],
          packages: packages ?? const [],
          baseTokenPerOrder: 1,
        );

    test('rupiahFor memakai tarif dari server, bukan asumsi', () {
      expect(catalog(rate: 1).rupiahFor(50000), 50000);
      expect(catalog(rate: 500).rupiahFor(100), 50000);
      expect(catalog(rate: 450).rupiahFor(500), 225000);
    });

    test('bestPackageRate memilih harga per token termurah', () {
      final c = catalog(packages: const [
        PublicPackage(code: 'STARTER', name: 'Starter', tokens: 200, price: 100000),
        PublicPackage(code: 'UMKM', name: 'UMKM', tokens: 500, price: 225000),
        PublicPackage(code: 'PRO', name: 'Pro', tokens: 1000, price: 400000),
      ]);
      // 100000/200=500, 225000/500=450, 400000/1000=400
      expect(c.bestPackageRate, 400);
    });

    test('bestPackageRate jatuh ke tokenRate bila tanpa paket', () {
      expect(catalog(rate: 1).bestPackageRate, 1);
      expect(catalog(rate: 500).bestPackageRate, 500);
    });

    test('parsing respons server', () {
      final c = PublicCatalog(
        tokenRate: 1,
        features: [PublicFeature.fromJson({'feature_key': 'PRODUCTS', 'name': 'Produk', 'cost': 2})],
        packages: [
          PublicPackage.fromJson({'code': 'UMKM', 'name': 'UMKM', 'tokens': 500, 'price': 225000}),
        ],
        baseTokenPerOrder: 1,
      );

      expect(c.tokenRate, 1);
      expect(c.features.single.key, 'PRODUCTS');
      expect(c.features.single.cost, 2);
      expect(c.packages.single.pricePerToken, 450);
      expect(c.baseTokenPerOrder, 1);
    });

    test('pricePerToken aman untuk token 0', () {
      const pkg = PublicPackage(code: 'X', name: 'X', tokens: 0, price: 100);
      expect(pkg.pricePerToken, 0);
    });
  });
}
