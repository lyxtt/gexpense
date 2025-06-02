import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();

  static Future<void> saveKey(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  static Future<String?> getKey(String key) async {
    return await _storage.read(key: key);
  }

  static Future<void> deleteKey(String key) async {
    await _storage.delete(key: key);
  }

  static Future<bool> hasKey(String key) async {
    final value = await _storage.read(key: key);
    return value != null;
  }

  static Future<void> saveLoginCredentials(String email, String password) async {
    await _storage.write(key: 'email', value: email);
    await _storage.write(key: 'password', value: password);
  }

  static Future<Map<String, String?>> getLoginCredentials() async {
    final email = await _storage.read(key: 'email');
    final password = await _storage.read(key: 'password');
    return {'email': email, 'password': password};
  }

  static Future<void> clearLoginCredentials() async {
    await _storage.delete(key: 'email');
    await _storage.delete(key: 'password');
  }
}
