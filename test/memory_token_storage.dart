import 'package:notely_ai/services/token_storage.dart';

/// In-memory [TokenStorage] for widget tests (no platform secure storage).
class MemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<void> clearAccessToken() async {
    _token = null;
  }

  @override
  Future<String?> readAccessToken() async => _token;

  @override
  Future<void> persistAccessToken(String token) async {
    _token = token;
  }
}
