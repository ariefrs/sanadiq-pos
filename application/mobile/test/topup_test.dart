import 'package:sanadiq_pos/features/topup/topup_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TopupPackage', () {
    test('menghitung harga per token', () {
      final pkg = TopupPackage.fromJson({
        'code': 'UMKM',
        'name': 'UMKM Favorit',
        'tokens': 500,
        'price': 225000,
        'price_before': 250000,
        'badge': 'Paling Populer',
        'is_popular': true,
      });

      expect(pkg.tokens, 500);
      expect(pkg.price, 225000);
      expect(pkg.priceBefore, 250000);
      expect(pkg.pricePerToken, 450);
      expect(pkg.isPopular, isTrue);
    });

    test('tidak membagi nol saat token 0', () {
      final pkg = TopupPackage.fromJson({
        'code': 'X',
        'name': 'X',
        'tokens': 0,
        'price': 0,
      });
      expect(pkg.pricePerToken, 0);
    });
  });

  group('TopupInvoice', () {
    test('membaca status & kode unik', () {
      final inv = TopupInvoice.fromJson({
        'order_id': 'EZT-KPKN-TOP-261118-9F73',
        'amount_paid': 225000,
        'unique_code': 595,
        'transfer_total': 225595,
        'tokens_rewarded': 500,
        'payment_status': 'waiting_verification',
        'payment_method': 'BCA',
        'bank_account_no': '8830192881',
        'bank_account_name': 'PT SANADIQ CLOUD INDONESIA',
      });

      expect(inv.orderId, 'EZT-KPKN-TOP-261118-9F73');
      expect(inv.uniqueCode, 595);
      expect(inv.transferTotal, 225595);
      expect(inv.isWaiting, isTrue);
      expect(inv.isVerified, isFalse);
      expect(inv.isRejected, isFalse);
    });

    test('transfer_total jatuh ke amount_paid bila tidak ada', () {
      final inv = TopupInvoice.fromJson({
        'order_id': 'X',
        'amount_paid': 100000,
        'tokens_rewarded': 200,
        'payment_status': 'pending',
      });
      expect(inv.transferTotal, 100000);
      expect(inv.uniqueCode, 0);
      expect(inv.isPending, isTrue);
    });

    test('status verified & rejected dikenali', () {
      final verified = TopupInvoice.fromJson({
        'order_id': 'A',
        'amount_paid': 1,
        'tokens_rewarded': 1,
        'payment_status': 'verified',
      });
      final rejected = TopupInvoice.fromJson({
        'order_id': 'B',
        'amount_paid': 1,
        'tokens_rewarded': 1,
        'payment_status': 'rejected',
        'reject_reason': 'Dana tidak masuk',
      });

      expect(verified.isVerified, isTrue);
      expect(rejected.isRejected, isTrue);
      expect(rejected.rejectReason, 'Dana tidak masuk');
    });
  });

  group('BankAccount', () {
    test('membaca rekening tujuan', () {
      final bank = BankAccount.fromJson({
        'code': 'BCA',
        'account_no': '8830192881',
        'account_name': 'PT SANADIQ CLOUD INDONESIA',
      });
      expect(bank.code, 'BCA');
      expect(bank.accountNo, '8830192881');
    });
  });
}
