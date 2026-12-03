import 'package:flutter_test/flutter_test.dart';

/// Label ringkas tombol preset nominal top-up.
/// Harus sama dengan `_shortAmount` di `topup_packages_screen.dart`.
String shortAmount(int amount) {
  if (amount >= 1000000) {
    final juta = amount / 1000000;
    return '${juta == juta.roundToDouble() ? juta.round() : juta.toStringAsFixed(1)}jt';
  }
  return '${(amount / 1000).round()}rb';
}

void main() {
  group('Label preset nominal', () {
    test('empat preset yang diminta', () {
      expect(shortAmount(50000), '50rb');
      expect(shortAmount(100000), '100rb');
      expect(shortAmount(500000), '500rb');
      expect(shortAmount(1000000), '1jt');
    });

    test('batas slider juga berlabel benar', () {
      expect(shortAmount(5000), '5rb');
      expect(shortAmount(50000000), '50jt');
    });

    test('nilai pecahan juta memakai satu desimal', () {
      expect(shortAmount(1500000), '1.5jt');
      expect(shortAmount(2500000), '2.5jt');
    });

    test('semua preset berada dalam rentang slider dan kelipatan 5.000', () {
      const presets = [50000, 100000, 500000, 1000000];
      for (final p in presets) {
        expect(p, greaterThanOrEqualTo(5000));
        expect(p, lessThanOrEqualTo(50000000));
        expect(p % 5000, 0);
      }
    });
  });
}
