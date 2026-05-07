import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _keyToken = 'auth_token';
  static const _keyUsername = 'auth_username';
  static const _keyEmail = 'auth_email';
  static const _keyUserId = 'auth_user_id';

  String? _token;
  String? _username;
  String? _email;
  String? _userId;

  String? get token => _token;
  String? get username => _username;
  String? get email => _email;
  bool get isLoggedIn => _token != null;

  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_keyToken);
    _username = prefs.getString(_keyUsername);
    _email = prefs.getString(_keyEmail);
    _userId = prefs.getString(_keyUserId);
    if (_token != null) ApiService.instance.setToken(_token);
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final data = await ApiService.instance.register(
      username: username,
      email: email,
      password: password,
    );
    await _persist(data);
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final data = await ApiService.instance.login(email: email, password: password);
    await _persist(data);
  }

  Future<void> logout() async {
    _token = null;
    _username = null;
    _email = null;
    _userId = null;
    ApiService.instance.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUsername);
    await prefs.remove(_keyEmail);
    await prefs.remove(_keyUserId);
  }

  Future<void> _persist(Map<String, dynamic> data) async {
    _token = data['token'] as String;
    final user = data['user'] as Map<String, dynamic>;
    _username = user['username'] as String?;
    _email = user['email'] as String?;
    _userId = user['id'] as String?;

    ApiService.instance.setToken(_token);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, _token!);
    if (_username != null) await prefs.setString(_keyUsername, _username!);
    if (_email != null) await prefs.setString(_keyEmail, _email!);
    if (_userId != null) await prefs.setString(_keyUserId, _userId!);
  }
}
