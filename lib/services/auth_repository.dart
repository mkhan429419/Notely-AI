import '../models/session_user.dart';
import 'auth_api_client.dart';
import 'token_storage.dart';

class AuthRepository {
  AuthRepository({
    required AuthApiClient client,
    required TokenStorage tokenStorage,
  })  : _client = client,
        _tokenStorage = tokenStorage;

  final AuthApiClient _client;
  final TokenStorage _tokenStorage;

  Future<SessionUser?> readPersistedSession() async {
    final token = await _tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) return null;
    try {
      return await _client.me(token);
    } on AuthApiException {
      await _tokenStorage.clearAccessToken();
      return null;
    }
  }

  Future<void> clearSession() => _tokenStorage.clearAccessToken();

  Future<String?> readAccessToken() => _tokenStorage.readAccessToken();

  Future<({SessionUser user, String token})> register({
    required String email,
    required String password,
    String name = '',
  }) async {
    final result = await _client.register(email: email, password: password, name: name);
    await _tokenStorage.persistAccessToken(result.token);
    return (user: result.user, token: result.token);
  }

  Future<({SessionUser user, String token})> login({
    required String email,
    required String password,
  }) async {
    final result = await _client.login(email: email, password: password);
    await _tokenStorage.persistAccessToken(result.token);
    return (user: result.user, token: result.token);
  }

  Future<({String message, String? devResetToken})> forgotPassword(String email) {
    return _client.forgotPassword(email);
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) {
    return _client.resetPassword(email: email, token: token, newPassword: newPassword);
  }
}
