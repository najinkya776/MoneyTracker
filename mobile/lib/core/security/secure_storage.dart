import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _pinKey = 'user_pin';
  static const _dbKeyKey = 'isar_db_key';
  static const _lastActiveKey = 'last_active_time';

  static Future<void> setPin(String pin) => _storage.write(key: _pinKey, value: pin);
  static Future<String?> getPin() => _storage.read(key: _pinKey);
  static Future<bool> hasPin() async => (await getPin()) != null;

  static Future<void> setDbKey(String key) => _storage.write(key: _dbKeyKey, value: key);
  static Future<String?> getDbKey() => _storage.read(key: _dbKeyKey);

  static Future<void> updateLastActive() =>
      _storage.write(key: _lastActiveKey, value: DateTime.now().millisecondsSinceEpoch.toString());

  static Future<DateTime?> getLastActive() async {
    final val = await _storage.read(key: _lastActiveKey);
    if (val == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(int.parse(val));
  }

  static Future<void> clearAll() => _storage.deleteAll();
}
