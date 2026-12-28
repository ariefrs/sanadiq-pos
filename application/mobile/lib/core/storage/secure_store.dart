import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Penyimpanan kredensial: JWT, refresh token, dan signed feature license.
class SecureStore {
  SecureStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  static const _kAccess = 'ez_access_token';
  static const _kRefresh = 'ez_refresh_token';
  static const _kMerchantCode = 'ez_merchant_code';
  static const _kOutletCode = 'ez_outlet_code';
  static const _kDeviceCode = 'ez_device_code';
  static const _kUserJson = 'ez_user_json';
  static const _kMerchantJson = 'ez_merchant_json';

  Future<String?> get accessToken => _storage.read(key: _kAccess);
  Future<String?> get refreshToken => _storage.read(key: _kRefresh);
  Future<String?> get merchantCode => _storage.read(key: _kMerchantCode);
  Future<String?> get outletCode => _storage.read(key: _kOutletCode);
  Future<String?> get deviceCode => _storage.read(key: _kDeviceCode);
  Future<String?> get userJson => _storage.read(key: _kUserJson);
  Future<String?> get merchantJson => _storage.read(key: _kMerchantJson);

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String merchantCode,
    required String outletCode,
    required String deviceCode,
    required String userJson,
    String? merchantJson,
  }) async {
    await Future.wait([
      _storage.write(key: _kAccess, value: accessToken),
      _storage.write(key: _kRefresh, value: refreshToken),
      _storage.write(key: _kMerchantCode, value: merchantCode),
      _storage.write(key: _kOutletCode, value: outletCode),
      _storage.write(key: _kDeviceCode, value: deviceCode),
      _storage.write(key: _kUserJson, value: userJson),
      if (merchantJson != null)
        _storage.write(key: _kMerchantJson, value: merchantJson),
    ]);
  }

  Future<void> updateTokens({required String accessToken, required String refreshToken}) async {
    await Future.wait([
      _storage.write(key: _kAccess, value: accessToken),
      _storage.write(key: _kRefresh, value: refreshToken),
    ]);
  }

  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: _kAccess),
      _storage.delete(key: _kRefresh),
      _storage.delete(key: _kMerchantCode),
      _storage.delete(key: _kOutletCode),
      _storage.delete(key: _kDeviceCode),
      _storage.delete(key: _kUserJson),
      _storage.delete(key: _kMerchantJson),
    ]);
  }
}
