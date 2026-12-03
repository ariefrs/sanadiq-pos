import 'package:sanadiq_pos/features/dashboard/widget_customize_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DashboardLayout', () {
    test('default menyembunyikan widget token', () {
      const layout = DashboardLayout();
      expect(layout.isVisible('kpi'), isTrue);
      expect(layout.isVisible('tokens'), isFalse);
      expect(layout.density, 'standard');
      expect(layout.autoHide, isTrue);
    });

    test('widget wajib selalu tampil walau ada di hidden', () {
      const layout = DashboardLayout(hidden: {'kpi', 'payments'});
      expect(layout.isVisible('kpi'), isTrue, reason: 'kpi wajib');
      expect(layout.isVisible('payments'), isFalse);
    });

    test('visibleCount menghitung widget yang tampil', () {
      const layout = DashboardLayout(hidden: {'tokens', 'branches'});
      // 8 widget, 2 disembunyikan
      expect(layout.visibleCount, 6);
    });

    test('round-trip JSON mempertahankan konfigurasi', () {
      const original = DashboardLayout(
        order: ['kpi', 'products', 'payments'],
        hidden: {'audit'},
        density: 'compact',
        autoHide: false,
      );

      final restored = DashboardLayout.fromJson(original.toJson());

      expect(restored.density, 'compact');
      expect(restored.autoHide, isFalse);
      expect(restored.hidden.contains('audit'), isTrue);
      expect(restored.order.first, 'kpi');
      expect(restored.order[1], 'products');
    });

    test('order yang tidak lengkap dilengkapi otomatis', () {
      final layout = DashboardLayout.fromJson({
        'order': ['kpi'],
        'hidden': <String>[],
      });

      // Semua widget harus terwakili agar tidak ada yang hilang dari dashboard.
      expect(layout.order.length, kDashboardWidgets.length);
      expect(layout.order.toSet().length, kDashboardWidgets.length);
    });

    test('id tidak dikenal dibuang dari order', () {
      final layout = DashboardLayout.fromJson({
        'order': ['kpi', 'tidak-ada', 'payments'],
      });
      expect(layout.order.contains('tidak-ada'), isFalse);
      expect(layout.order.contains('payments'), isTrue);
    });

    test('copyWith hanya mengubah field yang diminta', () {
      const layout = DashboardLayout();
      final updated = layout.copyWith(density: 'compact');

      expect(updated.density, 'compact');
      expect(updated.autoHide, layout.autoHide);
      expect(updated.hidden, layout.hidden);
    });
  });
}
