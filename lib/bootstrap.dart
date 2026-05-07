import 'package:notely_ai/core/config/api_config.dart';
import 'package:notely_ai/providers/auth_provider.dart';
import 'package:notely_ai/providers/notes_provider.dart';
import 'package:notely_ai/services/auth_api_client.dart';
import 'package:notely_ai/services/auth_repository.dart';
import 'package:notely_ai/services/notes_api_client.dart';
import 'package:notely_ai/services/secure_token_storage.dart';
import 'package:notely_ai/services/token_storage.dart';

/// Composes auth + notes providers with shared [TokenStorage] and loads notes when a token exists.
Future<({AuthProvider auth, NotesProvider notes})> bootstrapApp({
  TokenStorage? tokenStorage,
  String? apiBaseUrl,
}) async {
  final storage = tokenStorage ?? SecureTokenStorage();
  final base = apiBaseUrl ?? ApiConfig.baseUrl;
  final authClient = AuthApiClient(base);
  final repository = AuthRepository(client: authClient, tokenStorage: storage);
  final auth = AuthProvider(repository);
  await auth.hydrateFromStorage();

  final notesClient = NotesApiClient(base);
  final notes = NotesProvider(apiClient: notesClient, tokenStorage: storage);
  await notes.load();
  return (auth: auth, notes: notes);
}

/// Session-only bootstrap (e.g. tests that need auth without wiring notes).
Future<AuthProvider> bootstrapAuth({
  TokenStorage? tokenStorage,
  String? apiBaseUrl,
}) async {
  final boot = await bootstrapApp(tokenStorage: tokenStorage, apiBaseUrl: apiBaseUrl);
  return boot.auth;
}
