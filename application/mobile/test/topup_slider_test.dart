import 'package:flutter_test/flutter_test.dart';

/// Aturan slider nominal top-up harus sama antara klien dan server.
/// Nilai ini juga divalidasi backend (`/topup/request`).
const double kMinAmount = 5000;
const double kMaxAmount = 50000000;
const double kStep = 5000;

/// Kunci nilai slider ke kelipatan [kStep] — logika yang dipakai UI.
double snapToStep(double value) => (value / kStep).round() * kStep;

bool isValidAmount(num amount) =>
    amount >= kMinAmount && amount <= kMaxAmount && amount % kStep == 0;

void main() {
  group('Slider nominal top-up', () {
    test('batas minimal dan maksimal', () {
      expect(kMinAmount, 5000);
      expect(kMaxAmount, 50000000);
      expect(kStep, 5000);
    });

    test('jumlah pembagian slider bulat', () {
      final divisions = ((kMaxAmount - kMinAmount) / kStep).round();
      expect(divisions, 9999);
      // Nilai maksimum harus tercapai tepat di ujung slider.
      expect(kMinAmount + divisions * kStep, kMaxAmount);
    });

    test('snap ke kelipatan 5.000', () {
      expect(snapToStep(5000), 5000);
      expect(snapToStep(7000), 5000);
      expect(snapToStep(7500), 10000, reason: 'Dart round() membulatkan 1.5 ke atas');
      expect(snapToStep(49999999), 50000000);
      expect(snapToStep(12345), 10000);
    });

    test('validasi nominal sesuai aturan server', () {
      expect(isValidAmount(5000), isTrue);
      expect(isValidAmount(50000), isTrue);
      expect(isValidAmount(50000000), isTrue);

      expect(isValidAmount(4999), isFalse, reason: 'di bawah minimum');
      expect(isValidAmount(5001), isFalse, reason: 'bukan kelipatan 5.000');
      expect(isValidAmount(50000001), isFalse, reason: 'di atas maksimum');
      expect(isValidAmount(0), isFalse);
    });
  });
}
