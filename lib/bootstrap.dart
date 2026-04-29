import 'package:notely_ai/core/config/api_config.dart';
import 'package:notely_ai/providers/auth_provider.dart';
import 'package:notely_ai/services/auth_api_client.dart';
import 'package:notely_ai/services/auth_repository.dart';
import 'package:notely_ai/services/secure_token_storage.dart';
import 'package:notely_ai/services/token_storage.dart';

/// Composes [AuthRepository] + [AuthProvider] and restores session from storage.
Future<AuthProvider> bootstrapAuth({
  TokenStorage? tokenStorage,
  String? apiBaseUrl,
}) async {
  final storage = tokenStorage ?? SecureTokenStorage();
  final client = AuthApiClient(apiBaseUrl ?? ApiConfig.baseUrl);
  final repository = AuthRepository(client: client, tokenStorage: storage);
  final auth = AuthProvider(repository);
  await auth.hydrateFromStorage();
  return auth;
}
