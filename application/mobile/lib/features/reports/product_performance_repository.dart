import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';

/// Header produk (blok 1).
class ProductHeader {
  const ProductHeader({
    required this.id,
    required this.sku,
    required this.namaProduct,
    required this.satuan,
    required this.harga,
    required this.stok,
    required this.minStok,
    this.varian,
  });

  final int id;
  final String? sku;
  final String namaProduct;
  final String satuan;
  final double harga;
  final double stok;
  final double minStok;
  final String? varian;

  factory ProductHeader.fromJson(Map<String, dynamic> j) => ProductHeader(
        id: (j['id'] as num?)?.toInt() ?? 0,
        sku: j['sku'] as String?,
        namaProduct: j['nama_product'] as String? ?? '-',
        satuan: j['satuan'] as String? ?? 'Pcs',
        harga: (j['harga'] as num?)?.toDouble() ?? 0,
        stok: (j['stok_saat_ini'] as num?)?.toDouble() ?? 0,
        minStok: (j['min_stok'] as num?)?.toDouble() ?? 0,
        varian: j['varian'] as String?,
      );
}

class ProductPerformanceSummary {
  const ProductPerformanceSummary({
    required this.qtySold,
    required this.revenue,
    required this.orderCount,
    required this.avgPrice,
  });

  final double qtySold;
  final double revenue;
  final int orderCount;
  final double avgPrice;

  factory ProductPerformanceSummary.fromJson(Map<String, dynamic> j) =>
      ProductPerformanceSummary(
        qtySold: (j['qty_sold'] as num?)?.toDouble() ?? 0,
        revenue: (j['revenue'] as num?)?.toDouble() ?? 0,
        orderCount: (j['order_count'] as num?)?.toInt() ?? 0,
        avgPrice: (j['avg_price'] as num?)?.toDouble() ?? 0,
      );
}

class ProductTrendPoint {
  const ProductTrendPoint({
    required this.date,
    required this.qtySold,
    required this.revenue,
  });

  final String date;
  final double qtySold;
  final double revenue;

  factory ProductTrendPoint.fromJson(Map<String, dynamic> j) => ProductTrendPoint(
        date: j['date'] as String? ?? '',
        qtySold: (j['qty_sold'] as num?)?.toDouble() ?? 0,
        revenue: (j['revenue'] as num?)?.toDouble() ?? 0,
      );
}

class ProductOutletStat {
  const ProductOutletStat({
    required this.outletId,
    required this.name,
    required this.qtySold,
    required this.revenue,
  });

  final int outletId;
  final String name;
  final double qtySold;
  final double revenue;

  factory ProductOutletStat.fromJson(Map<String, dynamic> j) => ProductOutletStat(
        outletId: (j['outlet_id'] as num?)?.toInt() ?? 0,
        name: j['name'] as String? ?? '-',
        qtySold: (j['qty_sold'] as num?)?.toDouble() ?? 0,
        revenue: (j['revenue'] as num?)?.toDouble() ?? 0,
      );
}

class ProductStockMutation {
  const ProductStockMutation({
    required this.type,
    required this.source,
    required this.qty,
    required this.balanceAfter,
    required this.outletName,
    required this.createdAt,
  });

  final int type; // 0=IN, 1=OUT, 2=ADJUSTMENT
  final int source; // 1=sales, 2=purchase, 3=opname, 4=waste
  final double qty;
  final double balanceAfter;
  final String outletName;
  final DateTime createdAt;

  factory ProductStockMutation.fromJson(Map<String, dynamic> j) =>
      ProductStockMutation(
        type: (j['type'] as num?)?.toInt() ?? 0,
        source: (j['source'] as num?)?.toInt() ?? 0,
        qty: (j['qty'] as num?)?.toDouble() ?? 0,
        balanceAfter: (j['balance_after'] as num?)?.toDouble() ?? 0,
        outletName: j['outlet_name'] as String? ?? '',
        createdAt: _safeParseDate(j['created_at'] as String?),
      );

  static DateTime _safeParseDate(String? value) {
    if (value == null || value.isEmpty) return DateTime.now();
    return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
  }
}

class ProductPerformance {
  const ProductPerformance({
    required this.header,
    required this.summary,
    required this.trend,
    required this.outlets,
    required this.mutations,
  });

  final ProductHeader header;
  final ProductPerformanceSummary summary;
  final List<ProductTrendPoint> trend;
  final List<ProductOutletStat> outlets;
  final List<ProductStockMutation> mutations;

  factory ProductPerformance.fromJson(Map<String, dynamic> j) => ProductPerformance(
        header: ProductHeader.fromJson(
            (j['product'] as Map<String, dynamic>?) ?? const {}),
        summary: ProductPerformanceSummary.fromJson(
            (j['summary'] as Map<String, dynamic>?) ?? const {}),
        trend: (j['trend'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>()
            .map(ProductTrendPoint.fromJson)
            .toList(),
        outlets: (j['outlets'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>()
            .map(ProductOutletStat.fromJson)
            .toList(),
        mutations: (j['mutations'] as List<dynamic>? ?? const [])
            .cast<Map<String, dynamic>>()
            .map(ProductStockMutation.fromJson)
            .toList(),
      );
}

/// Detail performa produk, `range` = today | 7d | 30d (preset yang sama
/// dengan dashboard). Nilai dibaca di level atas body (respondRaw).
final productPerformanceProvider = FutureProvider.autoDispose
    .family<ProductPerformance, ({int productId, String range})>((ref, args) async {
  final api = ref.watch(apiClientProvider);
  final res = await api.get('/reports/products/${args.productId}/performance',
      query: {'range': args.range});
  return ProductPerformance.fromJson(res);
});