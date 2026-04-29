/// Abstraction for persisting the session JWT (enables tests with in-memory storage).
abstract class TokenStorage {
  Future<String?> readAccessToken();

  Future<void> persistAccessToken(String token);

  Future<void> clearAccessToken();
}
