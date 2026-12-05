import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'api_exception.dart';

/// Pemegang token JWT yang bisa dimutasi (dibaca oleh interceptor Dio).
class TokenHolder {
  String? token;
}

/// Dio client admin dengan interceptor JWT. Tanpa auto-refresh: 401
/// dipetakan ke [ApiException] dan ditangani di lapisan auth.
///
/// Semua method mengembalikan payload `data` dari envelope respons backend
/// `{ status, message, data }` — sehingga pemanggil tidak perlu meng-unwrap
/// manual. Pada `status: 'error'` dilempar [ApiException].
class ApiClient {
  ApiClient({required TokenHolder holder, this.onUnauthorized, Dio? dio})
      : _holder = holder,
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
        onRequest: (options, handler) {
          final token = _holder.token;
          if (token != null && token.isNotEmpty) {
            options.headers['authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;
  final TokenHolder _holder;

  /// Dipanggil saat respons 401 (token kadaluarsa/tidak sah).
  final void Function()? onUnauthorized;

  Dio get raw => _dio;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        onUnauthorized?.call();
      }
      throw ApiException.fromDio(e);
    }
  }

  /// Ambil `data` dari envelope `{ status, message, data }`.
  Object? _unwrap(dynamic body) {
    if (body is Map && body['status'] == 'error') {
      throw ApiException(
        statusCode: (body['status_code'] as num?)?.toInt(),
        code: 'ERROR',
        message: (body['message'] ?? 'Terjadi kesalahan.').toString(),
      );
    }
    if (body is Map && body.containsKey('data')) {
      return body['data'];
    }
    return body;
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) {
    return _guard(() async {
      final res = await _dio.get<dynamic>(path, queryParameters: query);
      return _unwrap(res.data);
    });
  }

  Future<dynamic> post(String path, {Object? data}) {
    return _guard(() async {
      final res = await _dio.post<dynamic>(
        path,
        data: data ?? const <String, dynamic>{},
      );
      return _unwrap(res.data);
    });
  }

  Future<dynamic> put(String path, {Object? data}) {
    return _guard(() async {
      final res = await _dio.put<dynamic>(path, data: data);
      return _unwrap(res.data);
    });
  }

  Future<dynamic> patch(String path, {Object? data}) {
    return _guard(() async {
      final res = await _dio.patch<dynamic>(path, data: data);
      return _unwrap(res.data);
    });
  }

  Future<void> delete(String path) {
    return _guard(() async {
      await _dio.delete<dynamic>(path);
    });
  }
}