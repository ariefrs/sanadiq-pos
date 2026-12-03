import 'package:sanadiq_pos/features/history/transaction_history_screen.dart';
import 'package:sanadiq_pos/features/settings/receipt_template_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('ReceiptTemplate', () {
    test('nilai default masuk akal', () {
      const t = ReceiptTemplate();
      expect(t.printLogo, isTrue);
      expect(t.fontType, 'B');
      expect(t.footerMessage, 'Terima kasih atas kunjungan Anda!');
    });

    test('round-trip JSON mempertahankan semua field', () {
      const original = ReceiptTemplate(
        printLogo: false,
        header1: 'WARUNG SOTO',
        header2: 'Cabang Bekasi',
        address: 'Jl. Mawar 1',
        showNpwp: true,
        fontType: 'A',
        boldHeader: false,
        tightSpacing: false,
        density: 'normal',
        footerMessage: 'Sampai jumpa',
      );

      final restored = ReceiptTemplate.fromJson(original.toJson());

      expect(restored.printLogo, isFalse);
      expect(restored.header1, 'WARUNG SOTO');
      expect(restored.header2, 'Cabang Bekasi');
      expect(restored.showNpwp, isTrue);
      expect(restored.fontType, 'A');
      expect(restored.boldHeader, isFalse);
      expect(restored.tightSpacing, isFalse);
      expect(restored.density, 'normal');
      expect(restored.footerMessage, 'Sampai jumpa');
    });

    test('copyWith hanya mengubah field yang diminta', () {
      const t = ReceiptTemplate();
      final updated = t.copyWith(header1: 'BARU');

      expect(updated.header1, 'BARU');
      expect(updated.fontType, t.fontType);
      expect(updated.printLogo, t.printLogo);
    });

    test('JSON kosong jatuh ke default', () {
      final t = ReceiptTemplate.fromJson({});
      expect(t.fontType, 'B');
      expect(t.printLogo, isTrue);
    });
  });

  group('HistoryRange', () {
    test('hari ini dimulai dari tengah malam', () {
      final range = HistoryRange.today();
      expect(range.from.hour, 0);
      expect(range.from.minute, 0);
      expect(range.to.isAfter(range.from), isTrue);
      expect(range.label, 'Hari ini');
    });

    test('kemarin berakhir sebelum hari ini', () {
      final yesterday = HistoryRange.yesterday();
      final today = HistoryRange.today();
      expect(yesterday.to.isBefore(today.from), isTrue);
      expect(yesterday.from.isBefore(yesterday.to), isTrue);
    });

    test('7 hari mencakup rentang yang benar', () {
      final range = HistoryRange.lastDays(7);
      final diff = range.to.difference(range.from).inDays;
      expect(diff, inInclusiveRange(6, 7));
      expect(range.label, '7 Hari');
    });

    test('rentang kustom mencakup seluruh hari terakhir', () {
      final range = HistoryRange.custom(DateTime(2026, 11, 1), DateTime(2026, 11, 5));
      expect(range.from, DateTime(2026, 11, 1));
      expect(range.to.hour, 23);
      expect(range.to.minute, 59);
    });
  });
}
