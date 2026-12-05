import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/dio_client.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.name,
    this.email,
    this.error,
    this.loading = false,
  });

  final AuthStatus status;
  final String? name;
  final String? email;
  final String? error;
  final bool loading;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    String? name,
    String? email,
    String? error,
    bool? loading,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      name: name ?? this.name,
      email: email ?? this.email,
      error: clearError ? null : (error ?? this.error),
      loading: loading ?? this.loading,
    );
  }
}

/// Pengelola sesi Super Admin (role_id = 1). Token disimpan di
/// `shared_preferences` (storage web / localStorage).
class AuthController extends StateNotifier<AuthState> {
  AuthController({required ApiClient api, required TokenHolder holder})
      : _api = api,
        _holder = holder,
        super(const AuthState()) {
    _restore();
  }

  static const _tokenKey = 'sndq_admin_token';
  static const _userKey = 'sndq_admin_user';

  final ApiClient _api;
  final TokenHolder _holder;

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      _holder.token = null;
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }
    _holder.token = token;
    final user = _decode(prefs.getString(_userKey));
    state = AuthState(
      status: AuthStatus.authenticated,
      name: user?['name'] as String?,
      email: user?['email'] as String?,
    );
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res =
          await _api.post('/auth/login', data: {'email': email, 'password': password});
      // ApiClient sudah meng-unwrap envelope; res = { user, merchant, tokens }.
      final user = _asMap(res['user']);
      final tokens = _asMap(res['tokens']);

      // Super Admin saja (role_id = 1).
      if (user['role_id'] != 1) {
        state = state.copyWith(
          loading: false,
          error: 'Akun ini bukan Super Admin. Gunakan akun dengan akses admin.',
        );
        return false;
      }

      final token = tokens['access_token'] as String? ?? '';
      if (token.isEmpty) {
        state = state.copyWith(
          loading: false,
          error: 'Respons login tidak memuat access token.',
        );
        return false;
      }

      _holder.token = token;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_userKey, jsonEncode(user));

      state = AuthState(
        status: AuthStatus.authenticated,
        name: user['name'] as String?,
        email: user['email'] as String?,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: e is Exception ? e.toString() : 'Terjadi kesalahan.',
      );
      return false;
    }
  }

  Future<void> logout() async {
    _holder.token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Map<String, dynamic>? _decode(String? json) {
    if (json == null || json.isEmpty) return null;
    try {
      return jsonDecode(json) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _asMap(Object? v) =>
      v is Map ? Map<String, dynamic>.from(v) : const <String, dynamic>{};
}