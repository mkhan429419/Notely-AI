import 'package:flutter/foundation.dart';

import '../models/session_user.dart';
import '../services/auth_api_client.dart';
import '../services/auth_repository.dart';
import '../services/translate_api_client.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;

  SessionUser? _user;
  bool _hydrated = false;

  SessionUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get hydrated => _hydrated;

  /// Call once at startup before [runApp].
  Future<void> hydrateFromStorage() async {
    _user = await _repository.readPersistedSession();
    _hydrated = true;
    notifyListeners();
  }

  Future<void> logout() async {
    await _repository.clearSession();
    _user = null;
    notifyListeners();
  }

  Future<String?> readAccessToken() => _repository.readAccessToken();

  Future<void> register({
    required String email,
    required String password,
    String name = '',
  }) async {
    final result = await _repository.register(email: email, password: password, name: name);
    _user = result.user;
    notifyListeners();
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final result = await _repository.login(email: email, password: password);
    _user = result.user;
    notifyListeners();
  }

  Future<({String message, String? devResetToken})> requestPasswordReset(String email) {
    return _repository.forgotPassword(email);
  }

  Future<void> resetPasswordWithToken({
    required String email,
    required String token,
    required String newPassword,
  }) {
    return _repository.resetPassword(
      email: email,
      token: token,
      newPassword: newPassword,
    );
  }

  String readableMessage(Object error) {
    if (error is AuthApiException) return error.message;
    if (error is TranslateApiException) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
