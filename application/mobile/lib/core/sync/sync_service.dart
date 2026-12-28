import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../database/app_database.dart';
import '../network/api_exception.dart';
import '../network/dio_client.dart';

class SyncResult {
  const SyncResult({
    required this.syncedCount,
    required this.pendingCount,
    this.tokenBalance,
    this.billingState,
    this.error,
  });

  final int syncedCount;
  final int pendingCount;
  final int? tokenBalance;
  final int? billingState;
  final String? error;

  bool get success => error == null;
}

/// Sync engine: kirim antrean order lokal secara batch, tiap 30 menit
/// dan otomatis saat koneksi kembali online.
class SyncService {
  SyncService({
    required AppDatabase db,
    required ApiClient api,
  })  : _db = db,
        _api = api;

  final AppDatabase _db;
  final ApiClient _api;

  Timer? _timer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _running = false;

  final _controller = StreamController<SyncResult>.broadcast();
  Stream<SyncResult> get results => _controller.stream;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(AppConfig.syncInterval, (_) => syncNow());

    _connectivitySub?.cancel();
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online) syncNow();
    });
  }

  void dispose() {
    _timer?.cancel();
    _connectivitySub?.cancel();
    _controller.close();
  }

  Future<SyncResult> syncNow() async {
    if (_running) {
      return SyncResult(syncedCount: 0, pendingCount: await _db.countUnsyncedOrders());
    }
    _running = true;

    try {
      final pending = await _db.unsyncedOrders();
      if (pending.isEmpty) {
        final result = SyncResult(syncedCount: 0, pendingCount: 0);
        _controller.add(result);
        return result;
      }

      final payload = <Map<String, dynamic>>[];
      for (final order in pending) {
        final details = await _db.detailsFor(order.id);
        payload.add({
          'client_uuid': order.clientUuid,
          'order_no': order.orderNo,
          'outlet_code': order.outletCode,
          'device_code': order.deviceCode,
          'tgl_order': order.tglOrder.toUtc().toIso8601String(),
          'sub_total': order.subTotal,
          'discount': order.discount,
          'discount_pct': order.discountPct,
          'vat': order.vat,
          'total': order.total,
          'pembayaran_via': order.pembayaranVia,
          'status': order.status,
          'jumlah_item': order.jumlahItem,
          'sumber': 'Offline',
          'customer_name': order.customerName,
          'queue_number': order.queueNumber,
          'details': details
              .map((d) => {
                    'product_id': d.productId,
                    'nama_product': d.namaProduct,
                    'qty': d.qty,
                    'harga': d.harga,
                    'sub_total': d.subTotal,
                    'total_details': d.totalDetails,
                  })
              .toList(),
        });
      }

      final response = await _api.post('/sync/orders', data: payload);
      final synced = (response['synced_uuids'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList();

      await _db.markSynced(synced);

      final result = SyncResult(
        syncedCount: synced.length,
        pendingCount: await _db.countUnsyncedOrders(),
        tokenBalance: response['token_balance'] as int?,
        billingState: response['billing_state'] as int?,
      );
      _controller.add(result);
      return result;
    } on ApiException catch (e) {
      debugPrint('Sync gagal: ${e.message}');
      final result = SyncResult(
        syncedCount: 0,
        pendingCount: await _db.countUnsyncedOrders(),
        error: e.message,
      );
      _controller.add(result);
      return result;
    } catch (e) {
      final result = SyncResult(
        syncedCount: 0,
        pendingCount: await _db.countUnsyncedOrders(),
        error: e.toString(),
      );
      _controller.add(result);
      return result;
    } finally {
      _running = false;
    }
  }

  /// Tarik katalog + fitur aktif dari server ke SQLite lokal.
  Future<void> pullCatalog() async {
    final productsRes = await _api.get('/products', query: {'limit': 200});
    final categoriesRes = await _api.get('/categories');
    final settingsRes = await _api.get('/settings/catalog');

    final products = (productsRes['data'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (p) => LocalProductsCompanion.insert(
            id: Value(p['id'] as int),
            sku: Value(p['sku'] as String?),
            namaProduct: p['nama_product'] as String,
            categoryId: Value(p['category_id'] as int?),
            categoryName: Value(p['category_name'] as String?),
            satuan: Value((p['satuan'] as String?) ?? 'Pcs'),
            foto: Value(p['foto'] as String?),
            harga: Value((p['harga'] as num?)?.toDouble() ?? 0),
            varian: Value(p['varian'] as String?),
            stok: Value((p['stok_saat_ini'] as num?)?.toDouble() ?? 0),
            isActive: Value((p['is_active'] as int? ?? 1) == 1),
          ),
        )
        .toList();

    final categories = (categoriesRes['data'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (c) => LocalCategoriesCompanion.insert(
            id: Value(c['id'] as int),
            name: c['category_name'] as String,
            type: Value((c['category_type'] as String?) ?? 'product'),
          ),
        )
        .toList();

    final settings = (settingsRes['data'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (s) => LocalSettingsCompanion.insert(
            featureKey: s['feature_key'] as String,
            name: s['name'] as String,
            isEnabled: Value((s['is_enabled'] as int? ?? 0) == 1),
            feePerOrder: Value((s['fee_per_order'] as num?)?.toInt() ?? 0),
          ),
        )
        .toList();

    await _db.replaceCatalog(products: products, categories: categories);
    await _db.replaceSettings(settings);
  }
}
