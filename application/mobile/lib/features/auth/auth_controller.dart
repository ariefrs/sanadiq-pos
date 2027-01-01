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
    this.pendingDevices = const [],
  });

  final AuthStatus status;
  final Map<String, dynamic>? user;
  final Map<String, dynamic>? merchant;
  final String? error;

  /// Pesan sekali-pakai untuk layar login (mis. "Sesi berakhir").
  final String? notice;
  final bool loading;

  /// Kandidat perangkat saat login (bila merchant punya >1 device) — dipakai
  /// layar pemilihan perangkat sebelum sesi difinalkan.
  final List<DeviceOption> pendingDevices;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    Map<String, dynamic>? user,
    Map<String, dynamic>? merchant,
    String? error,
    String? notice,
    bool? loading,
    List<DeviceOption>? pendingDevices,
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
      pendingDevices: pendingDevices ?? this.pendingDevices,
    );
  }
}

enum AuthStatus { unknown, authenticated, unauthenticated, selectingDevice }

/// Satu perangkat (gawai kasir) milik outlet, untuk dipilih saat login.
class DeviceOption {
  const DeviceOption({
    required this.outletId,
    required this.outletCode,
    required this.outletName,
    required this.deviceId,
    required this.deviceCode,
    required this.deviceName,
  });

  final int outletId;
  final String outletCode;
  final String outletName;
  final int deviceId;
  final String deviceCode;
  final String deviceName;
}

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

  Map<String, dynamic>? _pendingBody;

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await _api.post('/auth/login', data: {'email': email, 'password': password});
      return await _finalizeAfterAuth(res);
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
      return false;
    } catch (_) {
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
      return await _finalizeAfterAuth(res);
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

  /// Setelah login/register sukses: simpan token dulu, ambil daftar outlet +
  /// perangkat, lalu finalkan sesi. Bila merchant punya >1 perangkat, minta
  /// pengguna memilih (status `selectingDevice`).
  Future<bool> _finalizeAfterAuth(Map<String, dynamic> res) async {
    final body = res['data'] as Map<String, dynamic>? ?? const {};
    final tokens = body['tokens'] as Map<String, dynamic>? ?? const {};
    final accessToken = (tokens['access_token'] as String?) ?? '';
    final refreshToken = (tokens['refresh_token'] as String?) ?? '';

    if (accessToken.isEmpty) {
      state = state.copyWith(loading: false, error: 'Respons login tidak valid.');
      return false;
    }

    // Simpan token SEKARANG agar panggilan /outlets & /devices berikutnya lolos
    // auth (sebelumnya fetch terjadi sebelum token tersimpan → selalu gagal &
    // jatuh ke 'D1').
    await _store.updateTokens(accessToken: accessToken, refreshToken: refreshToken);

    final options = await _fetchDeviceOptions();

    if (options.length > 1) {
      _pendingBody = body;
      state = state.copyWith(
        status: AuthStatus.selectingDevice,
        loading: false,
        pendingDevices: options,
      );
      return true;
    }

    final chosen = options.isEmpty ? null : options.first;
    await _finalizeSession(body, [if (chosen != null) chosen]);
    return true;
  }

  /// Ambil outlet + perangkat milik merchant, digabung jadi opsi pilihan.
  Future<List<DeviceOption>> _fetchDeviceOptions() async {
    final options = <DeviceOption>[];
    try {
      final outletsRes = await _api.get('/outlets');
      final outlets = (outletsRes['data'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>();
      final devicesRes = await _api.get('/devices');
      final devices = (devicesRes['data'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>();

      for (final d in devices) {
        final outletId = (d['outlet_id'] as num?)?.toInt() ?? 0;
        Map<String, dynamic>? outlet;
        for (final o in outlets) {
          if ((o['id'] as num?)?.toInt() == outletId) {
            outlet = o;
            break;
          }
        }
        options.add(DeviceOption(
          outletId: outletId,
          outletCode: (outlet?['outlet_code'] as String?) ?? '',
          outletName: (outlet?['nama_outlet'] as String?) ?? '',
          deviceId: (d['id'] as num?)?.toInt() ?? 0,
          deviceCode: (d['device_code'] as String?) ?? '',
          deviceName: (d['device_name'] as String?) ?? '',
        ));
      }
    } catch (_) {
      // offline / role tanpa akses: tidak ada opsi
    }
    return options;
  }

  /// Pengguna memilih perangkat → finalkan sesi dengan identitas perangkat tsb.
  Future<bool> completeDeviceSelection(DeviceOption option) async {
    final body = _pendingBody;
    _pendingBody = null;
    if (body == null) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return false;
    }
    await _finalizeSession(body, [option]);
    return true;
  }

  /// Batal pilih perangkat → bersihkan token dan kembali ke login.
  Future<void> cancelDeviceSelection() async {
    _pendingBody = null;
    await _store.clear();
    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      loading: false,
      pendingDevices: const [],
    );
  }

  /// Simpan sesi penuh (dengan outlet/device terpilih) & tandai terautentikasi.
  Future<void> _finalizeSession(
      Map<String, dynamic> body, List<DeviceOption> chosen) async {
    final user = body['user'] as Map<String, dynamic>? ?? const {};
    final merchant = body['merchant'] as Map<String, dynamic>? ?? const {};
    final tokens = body['tokens'] as Map<String, dynamic>? ?? const {};
    final accessToken = (tokens['access_token'] as String?) ?? '';
    final refreshToken = (tokens['refresh_token'] as String?) ?? '';

    final opt = chosen.isNotEmpty ? chosen.first : null;

    await _store.saveSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      merchantCode: (merchant['code'] as String?) ?? (user['merchant_code'] as String?) ?? '',
      outletCode: opt?.outletCode ?? '',
      deviceCode: opt?.deviceCode ?? 'D1',
      userJson: jsonEncode(user),
      merchantJson: jsonEncode(merchant),
    );

    _expiring = false;
    state = state.copyWith(
      status: AuthStatus.authenticated,
      loading: false,
      user: user,
      merchant: merchant,
      pendingDevices: const [],
    );
    _sync.start();
    await _bootstrapLocalData();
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
