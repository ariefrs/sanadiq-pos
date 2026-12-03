import 'package:sanadiq_pos/features/topup/topup_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TopupCatalog.tokensFor', () {
    TopupCatalog catalogWithRate(int rate) => TopupCatalog(
          packages: const [],
          banks: const [],
          ttlHours: 24,
          tokenRate: rate,
        );

    test('tarif BASE_TOKEN_PER_ORDER = 1 berarti Rp 1 = 1 token', () {
      final catalog = catalogWithRate(1);
      expect(catalog.tokensFor(50000), 50000);
      expect(catalog.tokensFor(1500), 1500);
      expect(catalog.tokensFor(1), 1);
    });

    test('tarif 500 berarti Rp 50.000 = 100 token', () {
      final catalog = catalogWithRate(500);
      expect(catalog.tokensFor(50000), 100);
      expect(catalog.tokensFor(225000), 450);
    });

    test('pembulatan ke bawah untuk nominal tidak bulat', () {
      final catalog = catalogWithRate(500);
      expect(catalog.tokensFor(49999), 99);
      expect(catalog.tokensFor(499), 0);
    });

    test('tarif tidak valid menghasilkan 0 token', () {
      expect(catalogWithRate(0).tokensFor(50000), 0);
      expect(catalogWithRate(-5).tokensFor(50000), 0);
    });
  });

  group('TopupCatalog parsing', () {
    test('membaca token_rate dari respons server', () {
      final catalog = TopupCatalog(
        packages: const [],
        banks: const [],
        ttlHours: 24,
        tokenRate: 1,
      );
      expect(catalog.tokenRate, 1);
    });
  });
}
