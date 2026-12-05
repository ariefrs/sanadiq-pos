import '../models/admin_models.dart';
import 'dio_client.dart';

/// Akses data panel admin — memanggil endpoint `/api/v1/admin/*`.
/// ApiClient sudah meng-unwrap envelope, jadi hasilnya langsung berupa
/// objek/map/list `data`.
class AdminRepository {
  AdminRepository(this._api);

  final ApiClient _api;

  List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.map((e) => Map<String, dynamic>.from(e as Map)).toList()
      : const <Map<String, dynamic>>[];

  Map<String, dynamic> _map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};

  // ---------------------------------------------------------------------
  // Dashboard
  // ---------------------------------------------------------------------
  Future<DashboardData> dashboard() async =>
      DashboardData.fromJson(_map(await _api.get('/admin/dashboard')));

  // ---------------------------------------------------------------------
  // Merchant
  // ---------------------------------------------------------------------
  Future<List<Merchant>> merchants({String? status}) async {
    final query = (status != null && status != 'all') ? {'status': status} : null;
    return _list(await _api.get('/admin/merchants', query: query))
        .map(Merchant.fromJson)
        .toList();
  }

  Future<List<LogEntry>> merchantLogs(int id) async =>
      _list(await _api.get('/admin/merchants/$id/logs'))
          .map(LogEntry.fromJson)
          .toList();

  Future<Map<String, dynamic>> adjustTokens(
    int id, {
    required int amount,
    required String note,
    String? reference,
  }) async {
    final res = await _api.post(
      '/admin/merchants/$id/tokens',
      data: {'amount': amount, 'note': note, if (reference != null) 'reference': reference},
    );
    return _map(res);
  }

  // ---------------------------------------------------------------------
  // Paket top-up (CRUD)
  // ---------------------------------------------------------------------
  Future<List<TopupPackage>> packages() async =>
      _list(await _api.get('/admin/packages')).map(TopupPackage.fromJson).toList();

  Future<TopupPackage> createPackage({
    required String code,
    required String name,
    required double priceBefore,
    required int discountPct,
    String? badge,
    bool isPopular = false,
    bool isActive = true,
    int sortOrder = 0,
  }) async {
    final res = await _api.post('/admin/packages', data: {
      'code': code,
      'name': name,
      'price_before': priceBefore,
      'discount_pct': discountPct,
      if (badge != null) 'badge': badge,
      'is_popular': isPopular,
      'is_active': isActive,
      'sort_order': sortOrder,
    });
    return TopupPackage.fromJson(_map(res));
  }

  Future<TopupPackage> updatePackage(
    int id, {
    required String code,
    required String name,
    required double priceBefore,
    required int discountPct,
    String? badge,
    bool? isPopular,
    bool? isActive,
    int sortOrder = 0,
  }) async {
    final res = await _api.put('/admin/packages/$id', data: {
      'code': code,
      'name': name,
      'price_before': priceBefore,
      'discount_pct': discountPct,
      if (badge != null) 'badge': badge,
      'is_popular': isPopular ?? false,
      'is_active': isActive ?? true,
      'sort_order': sortOrder,
    });
    return TopupPackage.fromJson(_map(res));
  }

  Future<void> deletePackage(int id) => _api.delete('/admin/packages/$id');

  // ---------------------------------------------------------------------
  // Invoice
  // ---------------------------------------------------------------------
  Future<List<TopupInvoice>> invoices({String? status}) async {
    final query = (status != null && status != 'all') ? {'status': status} : null;
    return _list(await _api.get('/admin/invoices', query: query))
        .map(TopupInvoice.fromJson)
        .toList();
  }

  /// Verifikasi manual top-up (Super Admin) — mengkreditkan token.
  Future<Map<String, dynamic>> verifyInvoice(int id) async =>
      _map(await _api.post('/topup/invoices/$id/verify'));

  // ---------------------------------------------------------------------
  // Log sinkronisasi
  // ---------------------------------------------------------------------
  Future<List<SyncLog>> syncLogs({String? status}) async {
    final query = (status != null && status != 'all') ? {'status': status} : null;
    return _list(await _api.get('/admin/sync-logs', query: query))
        .map(SyncLog.fromJson)
        .toList();
  }

  // ---------------------------------------------------------------------
  // Notifikasi
  // ---------------------------------------------------------------------
  Future<List<NotificationItem>> notifications({String? type}) async {
    final query = (type != null && type != 'all') ? {'type': type} : null;
    return _list(await _api.get('/admin/notifications', query: query))
        .map(NotificationItem.fromJson)
        .toList();
  }

  Future<int> broadcast({required String title, required String message}) async {
    final res = await _api.post(
      '/admin/notifications/broadcast',
      data: {'title': title, 'message': message},
    );
    final recipients = _map(res)['recipients'];
    return recipients is num ? recipients.toInt() : 0;
  }
}