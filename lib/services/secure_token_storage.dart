import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'token_storage.dart';

/// Stores the JWT in the platform keychain / Keystore / encrypted preferences (web).
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'notely_ai_access_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readAccessToken() => _storage.read(key: _key);

  @override
  Future<void> persistAccessToken(String token) =>
      _storage.write(key: _key, value: token);

  @override
  Future<void> clearAccessToken() => _storage.delete(key: _key);
}
