import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../storage/secure_store.dart';
import 'api_exception.dart';

/// Hasil percobaan refresh token.
enum _RefreshResult { success, invalid, network }

/// Dio client dengan interceptor JWT + auto-refresh satu kali.
class ApiClient {
  ApiClient({required SecureStore store, Dio? dio})
      : _store = store,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiBaseUrl,
                connectTimeout: AppConfig.connectTimeout,
                receiveTimeout: AppConfig.receiveTimeout,
                headers: {'content-type': 'application/json'},
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _store.accessToken;
          if (token != null && token.isNotEmpty) {
            options.headers['authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final isAuthCall = error.requestOptions.path.contains('/auth/');

          if (status == 401 && !isAuthCall && error.requestOptions.extra['retried'] != true) {
            final result = await _tryRefresh();

            if (result == _RefreshResult.success) {
              final token = await _store.accessToken;
              final opts = error.requestOptions
                ..headers['authorization'] = 'Bearer $token'
                ..extra['retried'] = true;
              try {
                final response = await _dio.fetch<dynamic>(opts);
                return handler.resolve(response);
              } catch (_) {
                // jatuh ke penanganan sesi di bawah
              }
            } else if (result == _RefreshResult.invalid) {
              // Refresh token ditolak server (kedaluwarsa/terotasi): sesi
              // benar-benar berakhir. AuthController memasang callback ini
              // untuk membersihkan sesi & menampilkan pesan "sesi berakhir".
              onSessionExpired?.call();
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  final SecureStore _store;

  /// Dipanggil sekali saat refresh token ditolak server. AuthController
  /// memasang callback ini untuk membersihkan sesi & menampilkan pesan.
  void Function()? onSessionExpired;

  Dio get raw => _dio;

  Future<_RefreshResult> _tryRefresh() async {
    final refresh = await _store.refreshToken;
    if (refresh == null || refresh.isEmpty) return _RefreshResult.invalid;

    try {
      final response = await Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl)).post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refresh_token': refresh},
      );
      final data = response.data;
      if (data == null) return _RefreshResult.invalid;

      final tokens = (data['data'] as Map<String, dynamic>?)?['tokens'] as Map<String, dynamic>?;
      if (tokens == null) return _RefreshResult.invalid;

      final access = (tokens['access_token'] as String?) ?? '';
      if (access.isEmpty) return _RefreshResult.invalid;

      await _store.updateTokens(
        accessToken: access,
        refreshToken: (tokens['refresh_token'] as String?) ?? refresh,
      );
      return _RefreshResult.success;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 400 || code == 401 || code == 422) {
        return _RefreshResult.invalid;
      }
      debugPrint('Refresh token gagal (jaringan): $e');
      return _RefreshResult.network;
    } catch (e) {
      debugPrint('Refresh token gagal: $e');
      return _RefreshResult.network;
    }
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) {
    return _guard(() async {
      final res = await _dio.get<Map<String, dynamic>>(path, queryParameters: query);
      return res.data ?? <String, dynamic>{};
    });
  }

  Future<Map<String, dynamic>> post(String path, {Object? data}) {
    return _guard(() async {
      // Kirim objek kosong bila tidak ada payload: sebagian server menolak
      // `content-type: application/json` dengan body kosong.
      final res = await _dio.post<Map<String, dynamic>>(path, data: data ?? const <String, dynamic>{});
      return res.data ?? <String, dynamic>{};
    });
  }

  Future<Map<String, dynamic>> patch(String path, {Object? data}) {
    return _guard(() async {
      final res = await _dio.patch<Map<String, dynamic>>(path, data: data);
      return res.data ?? <String, dynamic>{};
    });
  }

  Future<Map<String, dynamic>> delete(String path) {
    return _guard(() async {
      final res = await _dio.delete<Map<String, dynamic>>(path);
      return res.data ?? <String, dynamic>{};
    });
  }
}
