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
    this.loading = false,
  });

  final AuthStatus status;
  final Map<String, dynamic>? user;
  final Map<String, dynamic>? merchant;
  final String? error;
  final bool loading;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    Map<String, dynamic>? user,
    Map<String, dynamic>? merchant,
    String? error,
    bool? loading,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      merchant: merchant ?? this.merchant,
      error: clearError ? null : (error ?? this.error),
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
    _restore();
  }

  final ApiClient _api;
  final SecureStore _store;
  final AppDatabase _db;
  final SyncService _sync;

  Future<void> _restore() async {
    final token = await _store.accessToken;
    if (token == null || token.isEmpty) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return;
    }

    final user = _decode(await _store.userJson);
    state = state.copyWith(status: AuthStatus.authenticated, user: user);

    try {
      final me = await _api.get('/auth/me');
      state = state.copyWith(user: me);
      await _store.saveSession(
        accessToken: token,
        refreshToken: (await _store.refreshToken) ?? '',
        merchantCode: (me['merchant_code'] as String?) ?? '',
        outletCode: (await _store.outletCode) ?? '',
        deviceCode: (await _store.deviceCode) ?? 'D1',
        userJson: jsonEncode(me),
      );
      _sync.start();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _store.clear();
        state = state.copyWith(status: AuthStatus.unauthenticated);
      }
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await _api.post('/auth/login', data: {'email': email, 'password': password});
      await _persistSession(res);
      state = state.copyWith(status: AuthStatus.authenticated, loading: false);
      _sync.start();
      await _bootstrapLocalData();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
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
      state = state.copyWith(status: AuthStatus.authenticated, loading: false);
      _sync.start();
      await _bootstrapLocalData();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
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
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Future<void> refreshBilling() async {
    try {
      final me = await _api.get('/auth/me');
      state = state.copyWith(user: me);
    } catch (_) {
      // offline: pertahankan data terakhir
    }
  }

  Future<void> _persistSession(Map<String, dynamic> res) async {
    final user = res['user'] as Map<String, dynamic>? ?? const {};
    final merchant = res['merchant'] as Map<String, dynamic>? ?? const {};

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
      accessToken: res['access_token'] as String,
      refreshToken: res['refresh_token'] as String,
      merchantCode: (merchant['code'] as String?) ?? (user['merchant_code'] as String?) ?? '',
      outletCode: outletCode,
      deviceCode: deviceCode,
      userJson: jsonEncode(user),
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
