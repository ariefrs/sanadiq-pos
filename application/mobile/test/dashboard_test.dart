import 'package:sanadiq_pos/features/dashboard/dashboard_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DashboardData', () {
    test('membaca KPI, pembayaran, kanal, dan jam sibuk', () {
      final data = DashboardData.fromJson({
        'kpi': {
          'revenue': 24850000,
          'order_count': 492,
          'items_sold': 1200,
          'avg_basket': 50500,
          'avg_per_hour': 1553000,
          'void_count': 4,
          'void_ratio': 0.8,
          'growth_pct': 18.4,
        },
        'payments': [
          {'method': 'QRIS', 'total': 12922000, 'percent': 52.0, 'tx_count': 256},
          {'method': 'Tunai', 'total': 7703500, 'percent': 31.0, 'tx_count': 152},
        ],
        'channels': [
          {'channel': 'Offline POS', 'order_count': 374, 'total': 18000000, 'percent': 76.0},
          {'channel': 'Online Delivery', 'order_count': 118, 'total': 6850000, 'percent': 24.0},
        ],
        'hourly': [
          {'hour': 12, 'order_count': 42},
          {'hour': 19, 'order_count': 58},
        ],
        'top_products': [
          {'name': 'Es Kopi Susu Aren', 'qty_sold': 84, 'revenue': 3680000, 'percent': 14.8},
        ],
        'low_stock': [
          {'name': 'Sirup Gula Aren', 'unit': 'L', 'stock': 1.2, 'min_stock': 3.0},
        ],
        'stock_mutations': {'total_in': 85, 'total_out': 72, 'total_waste': 1.2, 'entries': 42},
        'branches': [
          {'name': 'Pusat', 'order_count': 300, 'total': 16420000, 'percent': 66.0},
        ],
        'closings': [
          {'shift_number': 1, 'cashier_name': 'Rani', 'is_closing': true, 'discrepancy': 0},
        ],
        'billing': {'token_balance': 1420},
      });

      expect(data.kpi.revenue, 24850000);
      expect(data.kpi.orderCount, 492);
      expect(data.kpi.growthPct, 18.4);
      expect(data.kpi.voidRatio, 0.8);
      expect(data.payments.length, 2);
      expect(data.payments.first.method, 'QRIS');
      expect(data.channels.first.percent, 76.0);
      expect(data.hourly.length, 2);
      expect(data.topProducts.single.qtySold, 84);
      expect(data.lowStock.single.stock, 1.2);
      expect(data.stockIn, 85);
      expect(data.stockWaste, 1.2);
      expect(data.branches.single.percent, 66.0);
      expect(data.closings.single.cashierName, 'Rani');
      expect(data.tokenBalance, 1420);
    });

    test('tahan terhadap payload kosong', () {
      final data = DashboardData.fromJson({});
      expect(data.kpi.revenue, 0);
      expect(data.kpi.orderCount, 0);
      expect(data.kpi.growthPct, isNull);
      expect(data.payments, isEmpty);
      expect(data.hourly, isEmpty);
      expect(data.lowStock, isEmpty);
      expect(data.tokenBalance, 0);
    });

    test('growth negatif terbaca', () {
      final data = DashboardData.fromJson({
        'kpi': {'revenue': 1000, 'growth_pct': -89.2},
      });
      expect(data.kpi.growthPct, -89.2);
    });
  });
}
