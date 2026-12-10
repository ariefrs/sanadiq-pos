import 'package:dio/dio.dart';

class ApiException implements Exception {
  ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details,
  });

  final int? statusCode;
  final String code;
  final String message;
  final Object? details;

  bool get isUnauthorized => statusCode == 401;
  bool get isPaymentRequired => statusCode == 402;
  bool get isForbidden => statusCode == 403;
  bool get isNetworkError => statusCode == null;

  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    final target = e.requestOptions.uri.toString();

    if (response == null) {
      // Sertakan target & jenis kegagalan agar bisa didiagnosa dari layar.
      final reason = switch (e.type) {
        DioExceptionType.connectionTimeout => 'waktu koneksi habis',
        DioExceptionType.receiveTimeout => 'waktu tunggu respons habis',
        DioExceptionType.sendTimeout => 'waktu kirim habis',
        DioExceptionType.connectionError => 'koneksi ditolak / DNS gagal',
        DioExceptionType.badCertificate => 'sertifikat server tidak valid',
        DioExceptionType.cancel => 'permintaan dibatalkan',
        _ => 'tidak ada respons',
      };
      return ApiException(
        statusCode: null,
        code: 'NETWORK_ERROR',
        message: 'Tidak dapat terhubung ke server ($reason).\nTarget: $target',
      );
    }

    final data = response.data;
    if (data is Map && data['error'] is Map) {
      final err = data['error'] as Map;
      return ApiException(
        statusCode: response.statusCode,
        code: (err['code'] ?? 'ERROR').toString(),
        message: (err['message'] ?? 'Terjadi kesalahan.').toString(),
        details: err['details'],
      );
    }

    // Backend CI4 membalas `{status:'error', message:'...'}` (pesan di level
    // atas). Tampilkan pesan asli agar 401/422 tidak jatuh ke teks generik.
    if (data is Map && data['message'] is String && (data['message'] as String).trim().isNotEmpty) {
      return ApiException(
        statusCode: response.statusCode,
        code: ((data['status'] ?? 'ERROR').toString()).toUpperCase(),
        message: (data['message'] as String).trim(),
        details: data['data'],
      );
    }

    return ApiException(
      statusCode: response.statusCode,
      code: 'HTTP_${response.statusCode}',
      message: 'Permintaan gagal (${response.statusCode}).',
    );
  }

  @override
  String toString() => message;
}
