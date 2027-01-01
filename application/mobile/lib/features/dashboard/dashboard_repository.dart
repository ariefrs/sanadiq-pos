import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';

class DashboardKpi {
  const DashboardKpi({
    required this.revenue,
    required this.orderCount,
    required this.itemsSold,
    required this.avgBasket,
    required this.avgPerHour,
    required this.voidCount,
    required this.voidRatio,
    this.growthPct,
  });

  final double revenue;
  final int orderCount;
  final int itemsSold;
  final double avgBasket;
  final double avgPerHour;
  final int voidCount;
  final double voidRatio;
  final double? growthPct;

  factory DashboardKpi.fromJson(Map<String, dynamic> j) => DashboardKpi(
        revenue: (j['revenue'] as num?)?.toDouble() ?? 0,
        orderCount: (j['order_count'] as num?)?.toInt() ?? 0,
        itemsSold: (j['items_sold'] as num?)?.toInt() ?? 0,
        avgBasket: (j['avg_basket'] as num?)?.toDouble() ?? 0,
        avgPerHour: (j['avg_per_hour'] as num?)?.toDouble() ?? 0,
        voidCount: (j['void_count'] as num?)?.toInt() ?? 0,
        voidRatio: (j['void_ratio'] as num?)?.toDouble() ?? 0,
        growthPct: (j['growth_pct'] as num?)?.toDouble(),
      );
}

class PaymentMix {
  const PaymentMix({
    required this.method,
    required this.total,
    required this.percent,
    required this.txCount,
  });

  final String method;
  final double total;
  final double percent;
  final int txCount;

  factory PaymentMix.fromJson(Map<String, dynamic> j) => PaymentMix(
        method: j['method'] as String? ?? 'Lainnya',
        total: (j['total'] as num?)?.toDouble() ?? 0,
        percent: (j['percent'] as num?)?.toDouble() ?? 0,
        txCount: (j['tx_count'] as num?)?.toInt() ?? 0,
      );
}

class ChannelMix {
  const ChannelMix({
    required this.channel,
    required this.orderCount,
    required this.total,
    required this.percent,
  });

  final String channel;
  final int orderCount;
  final double total;
  final double percent;

  factory ChannelMix.fromJson(Map<String, dynamic> j) => ChannelMix(
        channel: j['channel'] as String? ?? '-',
        orderCount: (j['order_count'] as num?)?.toInt() ?? 0,
        total: (j['total'] as num?)?.toDouble() ?? 0,
        percent: (j['percent'] as num?)?.toDouble() ?? 0,
      );
}

class HourlyPoint {
  const HourlyPoint({required this.hour, required this.orderCount});

  final int hour;
  final int orderCount;

  factory HourlyPoint.fromJson(Map<String, dynamic> j) => HourlyPoint(
        hour: (j['hour'] as num?)?.toInt() ?? 0,
        orderCount: (j['order_count'] as num?)?.toInt() ?? 0,
      );
}

class TopProduct {
  const TopProduct({
    required this.productId,
    required this.name,
    required this.qtySold,
    required this.revenue,
    required this.percent,
  });

  final int productId;
  final String name;
  final int qtySold;
  final double revenue;
  final double percent;

  factory TopProduct.fromJson(Map<String, dynamic> j) => TopProduct(
        productId: (j['product_id'] as num?)?.toInt() ?? 0,
        name: j['name'] as String? ?? '-',
        qtySold: (j['qty_sold'] as num?)?.toInt() ?? 0,
        revenue: (j['revenue'] as num?)?.toDouble() ?? 0,
        percent: (j['percent'] as num?)?.toDouble() ?? 0,
      );
}

class CategoryPerformance {
  const CategoryPerformance({
    required this.name,
    required this.productCount,
    required this.qtySold,
    required this.revenue,
    required this.percent,
  });

  final String name;
  final int productCount;
  final int qtySold;
  final double revenue;
  final double percent;

  factory CategoryPerformance.fromJson(Map<String, dynamic> j) =>
      CategoryPerformance(
        name: j['name'] as String? ?? '-',
        productCount: (j['product_count'] as num?)?.toInt() ?? 0,
        qtySold: (j['qty_sold'] as num?)?.toInt() ?? 0,
        revenue: (j['revenue'] as num?)?.toDouble() ?? 0,
        percent: (j['percent'] as num?)?.toDouble() ?? 0,
      );
}

class LowStockItem {
  const LowStockItem({
    required this.name,
    required this.unit,
    required this.stock,
    required this.minStock,
  });

  final String name;
  final String unit;
  final double stock;
  final double minStock;

  factory LowStockItem.fromJson(Map<String, dynamic> j) => LowStockItem(
        name: j['name'] as String? ?? '-',
        unit: j['unit'] as String? ?? '',
        stock: (j['stock'] as num?)?.toDouble() ?? 0,
        minStock: (j['min_stock'] as num?)?.toDouble() ?? 0,
      );
}

class BranchContribution {
  const BranchContribution({
    required this.name,
    required this.orderCount,
    required this.total,
    required this.percent,
  });

  final String name;
  final int orderCount;
  final double total;
  final double percent;

  factory BranchContribution.fromJson(Map<String, dynamic> j) => BranchContribution(
        name: j['name'] as String? ?? '-',
        orderCount: (j['order_count'] as num?)?.toInt() ?? 0,
        total: (j['total'] as num?)?.toDouble() ?? 0,
        percent: (j['percent'] as num?)?.toDouble() ?? 0,
      );
}

class CashierAudit {
  const CashierAudit({
    required this.shiftNumber,
    required this.cashierName,
    required this.isClosing,
    required this.discrepancy,
  });

  final int shiftNumber;
  final String cashierName;
  final bool isClosing;
  final double discrepancy;

  factory CashierAudit.fromJson(Map<String, dynamic> j) => CashierAudit(
        shiftNumber: (j['shift_number'] as num?)?.toInt() ?? 1,
        cashierName: j['cashier_name'] as String? ?? '-',
        isClosing: j['is_closing'] as bool? ?? false,
        discrepancy: (j['discrepancy'] as num?)?.toDouble() ?? 0,
      );
}

class DashboardData {
  const DashboardData({
    required this.kpi,
    required this.payments,
    required this.channels,
    required this.hourly,
    required this.topProducts,
    required this.categoryPerformance,
    required this.lowStock,
    required this.stockIn,
    required this.stockOut,
    required this.stockWaste,
    required this.branches,
    required this.closings,
    required this.tokenBalance,
  });

  final DashboardKpi kpi;
  final List<PaymentMix> payments;
  final List<ChannelMix> channels;
  final List<HourlyPoint> hourly;
  final List<TopProduct> topProducts;
  final List<CategoryPerformance> categoryPerformance;
  final List<LowStockItem> lowStock;
  final double stockIn;
  final double stockOut;
  final double stockWaste;
  final List<BranchContribution> branches;
  final List<CashierAudit> closings;
  final int tokenBalance;

  factory DashboardData.fromJson(Map<String, dynamic> j) {
    final mut = (j['stock_mutations'] as Map<String, dynamic>?) ?? const {};
    final billing = (j['billing'] as Map<String, dynamic>?) ?? const {};

    return DashboardData(
      kpi: DashboardKpi.fromJson((j['kpi'] as Map<String, dynamic>?) ?? const {}),
      payments: (j['payments'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(PaymentMix.fromJson)
          .toList(),
      channels: (j['channels'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(ChannelMix.fromJson)
          .toList(),
      hourly: (j['hourly'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(HourlyPoint.fromJson)
          .toList(),
      topProducts: (j['top_products'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(TopProduct.fromJson)
          .toList(),
      categoryPerformance: (j['category_performance'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(CategoryPerformance.fromJson)
          .toList(),
      lowStock: (j['low_stock'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(LowStockItem.fromJson)
          .toList(),
      stockIn: (mut['total_in'] as num?)?.toDouble() ?? 0,
      stockOut: (mut['total_out'] as num?)?.toDouble() ?? 0,
      stockWaste: (mut['total_waste'] as num?)?.toDouble() ?? 0,
      branches: (j['branches'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(BranchContribution.fromJson)
          .toList(),
      closings: (j['closings'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(CashierAudit.fromJson)
          .toList(),
      tokenBalance: (billing['token_balance'] as num?)?.toInt() ?? 0,
    );
  }
}

final dashboardProvider =
    FutureProvider.autoDispose.family<DashboardData, String>((ref, range) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/dashboard', query: {'range': range});
  return DashboardData.fromJson(res);
});
