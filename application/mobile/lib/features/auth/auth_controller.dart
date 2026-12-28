import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/dio_client.dart';
import '../../core/storage/secure_store.dart';
import '../../core/sync/sync_service.dart';

class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.merchant,
    this.error,
    this.notice,
    this.loading = false,
  });

  final AuthStatus status;
  final Map<String, dynamic>? user;
  final Map<String, dynamic>? merchant;
  final String? error;

  /// Pesan sekali-pakai untuk layar login (mis. "Sesi berakhir").
  final String? notice;
  final bool loading;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    Map<String, dynamic>? user,
    Map<String, dynamic>? merchant,
    String? error,
    String? notice,
    bool? loading,
    bool clearError = false,
    bool clearNotice = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      merchant: merchant ?? this.merchant,
      error: clearError ? null : (error ?? this.error),
      notice: clearNotice ? null : (notice ?? this.notice),
      loading: loading ?? this.loading,
    );
  }
}

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthController extends StateNotifier<AuthState> {
  AuthController({
    required ApiClient api,
    required SecureStore store,
    required AppDatabase db,
    required SyncService sync,
  })  : _api = api,
        _store = store,
        _db = db,
        _sync = sync,
        super(const AuthState()) {
    _api.onSessionExpired = _handleSessionExpired;
    _restore();
  }

  final ApiClient _api;
  final SecureStore _store;
  final AppDatabase _db;
  final SyncService _sync;

  bool _expiring = false;

  /// Refresh token ditolak server → akhiri sesi & kembalikan ke login.
  void _handleSessionExpired() {
    if (_expiring) return;
    _expiring = true;
    _store.clear();
    _db.clearAll();
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      notice: 'Sesi Anda berakhir. Silakan masuk kembali.',
    );
  }

  /// Dipanggil layar login setelah menampilkan [notice] agar tidak berulang.
  void consumeNotice() {
    if (state.notice != null) {
      state = state.copyWith(clearNotice: true);
    }
  }

  Future<void> _restore() async {
    try {
      // Batas waktu agar pembacaan secure storage yang menggantung (bukan
      // sekadar melempar) tidak membuat layar splash stuck selamanya.
      final token = await _store.accessToken.timeout(const Duration(seconds: 8));
      if (token == null || token.isEmpty) {
        state = state.copyWith(status: AuthStatus.unauthenticated);
        return;
      }

      final user = _decode(await _store.userJson);
      final merchant = _decode(await _store.merchantJson);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        merchant: merchant,
      );

      try {
        final me = await _api.get('/auth/me');
        final meUser = (me['data'] as Map<String, dynamic>?)?['user'] as Map<String, dynamic>? ?? const <String, dynamic>{};
        final merged = <String, dynamic>{...?user, ...meUser};

        // Segarkan profil merchant (nama gerai) — best effort, agar nama tetap
        // tampil walau sesi dipulihkan dari versi sebelum fitur persist ini.
        var merch = merchant;
        try {
          final m = await _api.get('/merchants/me');
          if (m.isNotEmpty) {
            merch = m;
          }
        } catch (_) {
          // offline / tanpa akses: pakai merchant tersimpan
        }

        state = state.copyWith(user: merged, merchant: merch);
        await _store.saveSession(
          accessToken: token,
          refreshToken: (await _store.refreshToken) ?? '',
          merchantCode: (meUser['merchant_code'] as String?) ?? (await _store.merchantCode) ?? '',
          outletCode: (await _store.outletCode) ?? '',
          deviceCode: (await _store.deviceCode) ?? 'D1',
          userJson: jsonEncode(merged),
          merchantJson: jsonEncode(merch ?? const <String, dynamic>{}),
        );
        _sync.start();
      } on ApiException catch (e) {
        if (e.isUnauthorized) {
          await _store.clear();
          state = state.copyWith(status: AuthStatus.unauthenticated);
        }
      }
    } catch (_) {
      // Jangan pernah membiarkan status tetap `unknown` (splash menggantung).
      // Secure storage (flutter_secure_storage) bisa melempar PlatformException
      // pada sebagian perangkat — mis. setelah update APK, keystore gagal
      // membuka encryptedSharedPreferences. Tanpa catch ini `_restore` mati
      // diam-diam dan layar splash tak pernah berganti.
      try {
        await _store.clear();
      } catch (_) {
        // abaikan bila penyimpanan tidak bisa dibersihkan
      }
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await _api.post('/auth/login', data: {'email': email, 'password': password});
      await _persistSession(res);
      _expiring = false;
      state = state.copyWith(status: AuthStatus.authenticated, loading: false);
      _sync.start();
      await _bootstrapLocalData();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
      return false;
    } catch (_) {
      // Pertahankan tombol tidak macet pada error tak terduga (mis. parsing respons).
      state = state.copyWith(loading: false, error: 'Terjadi kesalahan tak terduga. Coba lagi.');
      return false;
    }
  }

  /// Minta tautan reset password ke email pengguna.
  Future<bool> forgotPassword(String email) async {
    try {
      await _api.post('/auth/forgot-password', data: {'email': email});
      return true;
    } on ApiException {
      return false;
    }
  }

  Future<bool> register({
    required String merchantName,
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await _api.post('/auth/register', data: {
        'merchant_name': merchantName,
        'name': name,
        'email': email,
        'password': password,
      });
      await _persistSession(res);
      _expiring = false;
      state = state.copyWith(status: AuthStatus.authenticated, loading: false);
      _sync.start();
      await _bootstrapLocalData();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
      return false;
    } catch (_) {
      // Pertahankan tombol tidak macet pada error tak terduga (mis. parsing respons).
      state = state.copyWith(loading: false, error: 'Terjadi kesalahan tak terduga. Coba lagi.');
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } catch (_) {
      // abaikan kegagalan jaringan saat logout
    }
    await _store.clear();
    await _db.clearAll();
    _expiring = false;
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Akhiri SEMUA sesi (semua perangkat) di server, lalu bersihkan sesi lokal.
  /// Mengembalikan `false` bila server tak terjangkau (sesi server belum dicabut).
  Future<bool> logoutAll() async {
    try {
      await _api.post('/auth/logout-all');
    } catch (_) {
      return false;
    }
    await _store.clear();
    await _db.clearAll();
    _expiring = false;
    state = const AuthState(status: AuthStatus.unauthenticated);
    return true;
  }

  Future<void> refreshBilling() async {
    try {
      final me = await _api.get('/auth/me');
      final meUser = (me['data'] as Map<String, dynamic>?)?['user'] as Map<String, dynamic>?;
      if (meUser != null && meUser.isNotEmpty) {
        state = state.copyWith(user: {...?state.user, ...meUser});
      }
    } catch (_) {
      // offline: pertahankan data terakhir
    }
  }

  Future<void> _persistSession(Map<String, dynamic> res) async {
    // Backend membungkus hasil di `data` (envelope `{status, message, data}`):
    //   data.user, data.merchant, data.tokens.{access_token, refresh_token}.
    final body = res['data'] as Map<String, dynamic>? ?? const {};
    final user = body['user'] as Map<String, dynamic>? ?? const {};
    final merchant = body['merchant'] as Map<String, dynamic>? ?? const {};
    final tokens = body['tokens'] as Map<String, dynamic>? ?? const {};
    final accessToken = (tokens['access_token'] as String?) ?? '';
    final refreshToken = (tokens['refresh_token'] as String?) ?? '';

    if (accessToken.isEmpty) {
      throw ApiException(
        statusCode: 500,
        code: 'AUTH_ERROR',
        message: 'Respons login tidak valid.',
      );
    }

    // Ambil outlet & device default dari server.
    String outletCode = '';
    String deviceCode = 'D1';
    try {
      final outlets = await _api.get('/outlets');
      final list = (outlets['data'] as List<dynamic>? ?? const []);
      if (list.isNotEmpty) {
        final first = list.first as Map<String, dynamic>;
        outletCode = (first['outlet_code'] as String?) ?? '';
        final devices = await _api.get('/devices', query: {'outlet_id': first['id']});
        final deviceList = (devices['data'] as List<dynamic>? ?? const []);
        if (deviceList.isNotEmpty) {
          deviceCode = ((deviceList.first as Map<String, dynamic>)['device_code'] as String?) ?? 'D1';
        }
      }
    } catch (_) {
      // offline / role tanpa akses outlet
    }

    await _store.saveSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      merchantCode: (merchant['code'] as String?) ?? (user['merchant_code'] as String?) ?? '',
      outletCode: outletCode,
      deviceCode: deviceCode,
      userJson: jsonEncode(user),
      merchantJson: jsonEncode(merchant),
    );

    state = state.copyWith(user: user, merchant: merchant);
  }

  Future<void> _bootstrapLocalData() async {
    try {
      await _sync.pullCatalog();
    } catch (_) {
      // offline: pakai cache yang ada
    }
  }

  Map<String, dynamic>? _decode(String? json) {
    if (json == null || json.isEmpty) return null;
    try {
      return jsonDecode(json) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
